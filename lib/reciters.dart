import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'store.dart';

class Moshaf {
  final int id;
  final String name, server;
  final Set<int> surahs;
  const Moshaf(this.id, this.name, this.server, this.surahs);
}

class Reciter {
  final int id;
  final String name;
  final List<Moshaf> moshafs;
  const Reciter(this.id, this.name, this.moshafs);
}

class Reciters {
  static const url = 'https://www.mp3quran.net/api/v3/reciters?language=ar';
  static List<Reciter>? _mem;

  static List<Reciter> parse(String raw) {
    final list = (jsonDecode(raw) as Map)['reciters'] as List;
    final out = <Reciter>[];
    for (final r in list) {
      final ms = <Moshaf>[];
      for (final m in (r['moshaf'] as List? ?? [])) {
        final server = (m['server'] ?? '').toString();
        if (server.isEmpty) continue;
        final ids = <int>{};
        for (final x in (m['surah_list'] ?? '').toString().split(',')) {
          final v = int.tryParse(x.trim());
          if (v != null) ids.add(v);
        }
        ms.add(Moshaf((m['id'] as num).toInt(), (m['name'] ?? '').toString(), server, ids));
      }
      if (ms.isNotEmpty) out.add(Reciter((r['id'] as num).toInt(), r['name'].toString().trim(), ms));
    }
    return out;
  }

  static Future<List<Reciter>> load() async {
    if (_mem != null) return _mem!;
    _mem = parse(await rootBundle.loadString('assets/reciters.json'));
    return _mem!;
  }

  /// تحديث القائمة من الإنترنت (في الذاكرة فقط)
  static Future<bool> refresh() async {
    try {
      final c = HttpClient();
      final req = await c.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 15));
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return false;
      final body = await res.transform(utf8.decoder).join();
      final list = parse(body);
      if (list.length < 100) return false;
      _mem = list;
      return true;
    } catch (_) {
      return false;
    }
  }

  static (Reciter, Moshaf) resolve(List<Reciter> rs, Store s) {
    final r = rs.firstWhere(
      (x) => x.id == s.reciterId,
      orElse: () => rs.firstWhere((x) => x.name.contains('العفاسي'), orElse: () => rs.first),
    );
    final m = r.moshafs.firstWhere(
      (x) => x.id == s.moshafId,
      orElse: () => r.moshafs.firstWhere((x) => x.name.contains('حفص'), orElse: () => r.moshafs.first),
    );
    return (r, m);
  }
}

class QuranPlayer extends ChangeNotifier {
  final AudioPlayer _p = AudioPlayer();
  int surah = 0;
  String reciter = '';
  bool playing = false, loading = false;
  String? error;
  Duration pos = Duration.zero, dur = Duration.zero;

  QuranPlayer() {
    _p.onPlayerStateChanged.listen((st) {
      playing = st == PlayerState.playing;
      if (playing) loading = false;
      if (st == PlayerState.completed) pos = Duration.zero;
      notifyListeners();
    });
    _p.onPositionChanged.listen((d) {
      pos = d;
      notifyListeners();
    });
    _p.onDurationChanged.listen((d) {
      dur = d;
      notifyListeners();
    });
  }

  Future<void> play(int n, String name, String server) async {
    aplayer.stop();
    final base = server.endsWith('/') ? server : '$server/';
    final link = '$base${n.toString().padLeft(3, '0')}.mp3';
    surah = n;
    reciter = name;
    loading = true;
    error = null;
    pos = Duration.zero;
    dur = Duration.zero;
    notifyListeners();
    try {
      await _p.stop();
      await _p.play(UrlSource(link));
    } catch (_) {
      _fail();
      return;
    }
    Future.delayed(const Duration(seconds: 20), () {
      if (loading && surah == n) _fail();
    });
  }

  void _fail() {
    loading = false;
    playing = false;
    error = 'تعذّر التشغيل، تأكد من اتصالك بالإنترنت';
    notifyListeners();
  }

  Future<void> toggle() async {
    if (playing) {
      await _p.pause();
    } else {
      await _p.resume();
    }
  }

  Future<void> seek(Duration d) => _p.seek(d);

  Future<void> stop() async {
    try {
      await _p.stop();
    } catch (_) {}
    playing = false;
    loading = false;
    pos = Duration.zero;
    notifyListeners();
  }
}

final QuranPlayer qplayer = QuranPlayer();

class AyahReciter {
  final String name, folder;
  const AyahReciter(this.name, this.folder);
}

class AyahReciters {
  static List<AyahReciter>? _mem;

  static Future<List<AyahReciter>> load() async {
    if (_mem != null) return _mem!;
    try {
      final raw = await rootBundle.loadString('assets/ayah_reciters.json');
      final l = jsonDecode(raw) as List;
      _mem = [for (final x in l) AyahReciter(x['name'] as String, x['folder'] as String)];
      if (_mem!.isEmpty) throw StateError('empty');
    } catch (_) {
      _mem = const [AyahReciter('مشاري راشد العفاسي', 'Alafasy_128kbps')];
    }
    return _mem!;
  }
}

/// تلاوة آية بآية (everyayah.com) مع تتبّع الآية الجارية
class AyahPlayer extends ChangeNotifier {
  final AudioPlayer _p = AudioPlayer();
  bool active = false, playing = false, loading = false;
  int surah = 0, ayah = 0, end = 0, repeatMode = 0, _rep = 0;
  double rate = 1.0;
  String folder = '', name = '';
  String? error;

  AyahPlayer() {
    _p.onPlayerComplete.listen((_) => _done());
    _p.onPlayerStateChanged.listen((st) {
      playing = st == PlayerState.playing;
      if (playing) loading = false;
      notifyListeners();
    });
  }

  String get _url =>
      'https://everyayah.com/data/$folder/${surah.toString().padLeft(3, '0')}${(ayah + 1).toString().padLeft(3, '0')}.mp3';

  Future<void> start(int s, int a, int endExclusive, String f, String n) async {
    await qplayer.stop();
    surah = s;
    ayah = a;
    end = endExclusive;
    folder = f;
    name = n;
    active = true;
    _rep = 0;
    await _playCur();
  }

  Future<void> _playCur() async {
    loading = true;
    error = null;
    notifyListeners();
    final id = surah * 1000 + ayah;
    try {
      await _p.stop();
      await _p.play(UrlSource(_url));
      await _p.setPlaybackRate(rate);
    } catch (_) {
      _fail();
      return;
    }
    Future.delayed(const Duration(seconds: 15), () {
      if (loading && active && surah * 1000 + ayah == id) _fail();
    });
  }

  void _fail() {
    loading = false;
    playing = false;
    error = 'تعذّر تشغيل الآية، تأكد من اتصالك بالإنترنت';
    notifyListeners();
  }

  void _done() {
    if (!active) return;
    if (repeatMode == 2 || (repeatMode == 1 && _rep < 2)) {
      _rep++;
      _playCur();
      return;
    }
    _rep = 0;
    if (ayah + 1 < end) {
      ayah++;
      _playCur();
    } else {
      active = false;
      playing = false;
      notifyListeners();
    }
  }

  Future<void> next() async {
    if (ayah + 1 < end) {
      ayah++;
      _rep = 0;
      await _playCur();
    }
  }

  Future<void> prev() async {
    if (ayah > 0) {
      ayah--;
      _rep = 0;
      await _playCur();
    }
  }

  Future<void> toggle() async {
    if (playing) {
      await _p.pause();
    } else if (!loading) {
      try {
        await _p.resume();
      } catch (_) {}
    }
  }

  void cycleRepeat() {
    repeatMode = (repeatMode + 1) % 3;
    _rep = 0;
    notifyListeners();
  }

  Future<void> cycleRate() async {
    const rs = [1.0, 0.75, 1.25, 1.5];
    final i = rs.indexOf(rate);
    rate = rs[(i + 1) % rs.length];
    try {
      await _p.setPlaybackRate(rate);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> stop() async {
    final was = active;
    active = false;
    playing = false;
    loading = false;
    try {
      await _p.stop();
    } catch (_) {}
    if (was) notifyListeners();
  }
}

final AyahPlayer aplayer = AyahPlayer();
