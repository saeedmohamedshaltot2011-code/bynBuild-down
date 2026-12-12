import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<(String, List<String>)> groups = [
  ('الأذكار الأساسية', [
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللَّهُ أَكْبَرُ',
    'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَٰهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ',
    'مَا شَاءَ اللَّهُ لَا قُوَّةَ إِلَّا بِاللَّهِ',
  ]),
  ('التهليل والتوحيد', [
    'لَا إِلَٰهَ إِلَّا اللَّهُ',
    'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'لَا إِلَٰهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ',
  ]),
  ('الاستغفار', [
    'أَسْتَغْفِرُ اللَّهَ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ',
    'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي',
  ]),
  ('الصلاة على النبي ﷺ', [
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ',
    'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ',
  ]),
  ('التوكل والدعاء', [
    'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
    'حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ',
    'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ',
    'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
    'اللَّهُمَّ اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ وَالْمُؤْمِنَاتِ',
  ]),
];

final List<String> defaults = [for (final g in groups) ...g.$2];

const accentsClassic = [
  Color(0xFF0F6B4F),
  Color(0xFF0E5E6F),
  Color(0xFF1B4079),
  Color(0xFF7B2D4F),
  Color(0xFF8A6A1F),
  Color(0xFF4A4E69),
];

const accentsRoyal = [
  Color(0xFF0B6E5C),
  Color(0xFF123C69),
  Color(0xFF5B2A86),
  Color(0xFF8B1E3F),
  Color(0xFF0F4C5C),
  Color(0xFF2B2D42),
];

const accentsWood = [
  Color(0xFF6B4423),
  Color(0xFF8C5A2B),
  Color(0xFF7A3B2E),
  Color(0xFF5E6B3A),
  Color(0xFF4F5D6B),
  Color(0xFF3E3A36),
];

// ---------- الأصوات (تُولَّد برمجيًا، بلا ملفات) ----------
const int _rate = 22050;

List<double> _synth(List<List<double>> parts, double dur, double decay) {
  final n = (dur * _rate).round();
  final out = List<double>.filled(n, 0);
  for (var i = 0; i < n; i++) {
    final t = i / _rate;
    final env = exp(-t * decay) * min(1.0, t / 0.002);
    var v = 0.0;
    for (final p in parts) {
      v += sin(2 * pi * p[0] * t) * p[1];
    }
    out[i] = v * env;
  }
  return out;
}

Uint8List _wav(List<double> s) {
  final n = s.length;
  final b = ByteData(44 + n * 2);
  void tag(int o, String t) {
    for (var i = 0; i < 4; i++) {
      b.setUint8(o + i, t.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  b.setUint32(4, 36 + n * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little);
  b.setUint16(22, 1, Endian.little);
  b.setUint32(24, _rate, Endian.little);
  b.setUint32(28, _rate * 2, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  b.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    final v = (s[i] * 0.85).clamp(-1.0, 1.0);
    b.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
  }
  return b.buffer.asUint8List();
}

class Sfx {
  static const names = ['نقرة', 'خشب', 'حبة', 'جرس'];

  final List<Uint8List> taps = [
    _wav(_synth([[2200, 0.6], [1100, 0.4]], 0.04, 90)),
    _wav(_synth([[620, 0.6], [1240, 0.3], [1900, 0.1]], 0.12, 40)),
    _wav(_synth([[880, 0.6], [1760, 0.25]], 0.16, 26)),
    _wav(_synth([[1318, 0.5], [2637, 0.25], [3950, 0.1]], 0.7, 6)),
  ];

  final Uint8List done = _wav([
    ..._synth([[784, 0.5], [1568, 0.25]], 0.16, 12),
    ..._synth([[1175, 0.5], [2350, 0.25]], 0.7, 5),
  ]);

  final List<AudioPlayer> _pool = [];
  int _i = 0;

  Sfx() {
    for (var k = 0; k < 3; k++) {
      final p = AudioPlayer();
      p
          .setAudioContext(AudioContext(
            android: AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
          ))
          .catchError((_) {});
      _pool.add(p);
    }
  }

  Future<void> _play(Uint8List b, double vol) async {
    try {
      final p = _pool[_i++ % _pool.length];
      await p.play(BytesSource(b), volume: vol);
    } catch (_) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  void tap(int type, double vol) => _play(taps[type.clamp(0, taps.length - 1)], vol);
  void complete(double vol) => _play(done, vol);
}

// ---------- الحالة ----------
class Store extends ChangeNotifier {
  final SharedPreferences p;
  final Sfx sfx = Sfx();

  late bool haptic, soundOn, doneSound, wirdOn, wirdManual, signedIn, skipped, showFrame, tBars, tAuto;
  late int hapticLevel, soundType, themeMode, accent, target, total, today;
  late double volume, textScale, quranScale, aRate;
  late int reciterId, moshafId, lastSurah, lastPage, readMode, strict, wirdPages, wirdHour, wirdMinute, look, skin, mushafPaper, tMode, aRepeat;
  late Map<String, List<int>> mem;
  late String sel, day, reciterName, wirdDay, userName, userEmail, userPhoto, ayahFolder, ayahName, sttLocale, accountKind;
  late List<int> wirdRead;
  VoidCallback? onWirdChanged;
  late List<String> custom;
  late Map<String, int> counts;

  Store(this.p) {
    haptic = p.getBool('haptic') ?? true;
    hapticLevel = (p.getInt('hlevel') ?? 1).clamp(0, 2);
    soundOn = p.getBool('sound') ?? true;
    doneSound = p.getBool('done') ?? true;
    soundType = (p.getInt('stype') ?? 1).clamp(0, 3);
    volume = p.getDouble('vol') ?? 0.7;
    themeMode = p.getInt('tmode') ?? (p.getBool('dark') == true ? 2 : 0);
    accent = (p.getInt('accent') ?? 0).clamp(0, 5);
    textScale = p.getDouble('tscale') ?? 1.0;
    reciterId = p.getInt('rid') ?? 0;
    moshafId = p.getInt('mid') ?? 0;
    lastSurah = p.getInt('lastsurah') ?? 0;
    reciterName = p.getString('rname') ?? '';
    lastPage = p.getInt('lastpage') ?? 1;
    readMode = p.getInt('rmode') ?? 1;
    strict = (p.getInt('strict2') ?? 0).clamp(0, 2);
    wirdOn = p.getBool('wirdon') ?? false;
    wirdManual = p.getBool('wmanual') ?? false;
    wirdPages = p.getInt('wpages') ?? 5;
    wirdHour = p.getInt('whour') ?? 20;
    wirdMinute = p.getInt('wmin') ?? 0;
    wirdDay = p.getString('wday') ?? _day();
    wirdRead = (p.getStringList('wread') ?? []).map((e) => int.tryParse(e) ?? 0).toList();
    signedIn = p.getBool('signedin') ?? false;
    skipped = p.getBool('skipped') ?? false;
    userName = p.getString('uname') ?? '';
    userEmail = p.getString('uemail') ?? '';
    userPhoto = p.getString('uphoto') ?? '';
    ayahFolder = p.getString('afolder') ?? 'Alafasy_128kbps';
    ayahName = p.getString('aname') ?? 'مشاري راشد العفاسي';
    sttLocale = p.getString('sttloc') ?? '';
    accountKind = p.getString('acckind') ?? 'google';
    look = (p.getInt('look2') ?? 2).clamp(0, 2);
    skin = (p.getInt('skin2') ?? 0).clamp(0, 2);
    mushafPaper = (p.getInt('mpaper') ?? 0).clamp(0, 2);
    tMode = (p.getInt('tmode2') ?? 0).clamp(0, 2);
    aRepeat = (p.getInt('arepeat') ?? 0).clamp(0, 2);
    showFrame = p.getBool('mframe') ?? true;
    tBars = p.getBool('tbars') ?? true;
    tAuto = p.getBool('tauto') ?? true;
    quranScale = p.getDouble('qscale') ?? 1.0;
    aRate = p.getDouble('arate') ?? 1.0;
    mem = {};
    final rawMem = p.getString('mem');
    if (rawMem != null) {
      try {
        (jsonDecode(rawMem) as Map).forEach((k, v) {
          mem[k as String] = (v as List).map((e) => e as int).toList();
        });
      } catch (_) {}
    }
    target = p.getInt('target') ?? 33;
    total = p.getInt('total') ?? 0;
    today = p.getInt('today') ?? 0;
    day = p.getString('day') ?? _day();
    sel = p.getString('sel') ?? defaults.first;
    custom = p.getStringList('custom') ?? [];
    final raw = p.getString('counts');
    counts = raw == null ? {} : Map<String, int>.from(jsonDecode(raw) as Map);
    if (!all.contains(sel)) sel = defaults.first;
    _roll();
    _rollWird();
  }

  String _day() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  void _roll() {
    final d = _day();
    if (d != day) {
      day = d;
      today = 0;
    }
  }

  bool get entered => signedIn || skipped;
  List<Color> get accents => look == 1 ? accentsWood : (look == 2 ? accentsRoyal : accentsClassic);
  List<String> get all => [...defaults, ...custom];
  int get count => counts[sel] ?? 0;

  int get inRound {
    final c = count;
    if (target == 0 || c == 0) return c;
    final m = c % target;
    return m == 0 ? target : m;
  }

  int get rounds => target == 0 ? 0 : count ~/ target;
  bool get roundDone => target > 0 && count > 0 && count % target == 0;

  void _save() {
    p.setBool('haptic', haptic);
    p.setInt('hlevel', hapticLevel);
    p.setBool('sound', soundOn);
    p.setBool('done', doneSound);
    p.setInt('stype', soundType);
    p.setDouble('vol', volume);
    p.setInt('tmode', themeMode);
    p.setInt('accent', accent);
    p.setDouble('tscale', textScale);
    p.setInt('rid', reciterId);
    p.setInt('mid', moshafId);
    p.setInt('lastsurah', lastSurah);
    p.setString('rname', reciterName);
    p.setInt('lastpage', lastPage);
    p.setInt('rmode', readMode);
    p.setInt('strict2', strict);
    p.setBool('wirdon', wirdOn);
    p.setBool('wmanual', wirdManual);
    p.setInt('wpages', wirdPages);
    p.setInt('whour', wirdHour);
    p.setInt('wmin', wirdMinute);
    p.setString('wday', wirdDay);
    p.setStringList('wread', wirdRead.map((e) => '$e').toList());
    p.setBool('signedin', signedIn);
    p.setBool('skipped', skipped);
    p.setString('uname', userName);
    p.setString('uemail', userEmail);
    p.setString('uphoto', userPhoto);
    p.setString('afolder', ayahFolder);
    p.setString('aname', ayahName);
    p.setString('sttloc', sttLocale);
    p.setString('acckind', accountKind);
    p.setInt('look2', look);
    p.setInt('skin2', skin);
    p.setInt('mpaper', mushafPaper);
    p.setInt('tmode2', tMode);
    p.setInt('arepeat', aRepeat);
    p.setBool('mframe', showFrame);
    p.setBool('tbars', tBars);
    p.setBool('tauto', tAuto);
    p.setDouble('qscale', quranScale);
    p.setDouble('arate', aRate);
    p.setString('mem', jsonEncode(mem));
    p.setInt('target', target);
    p.setInt('total', total);
    p.setInt('today', today);
    p.setString('day', day);
    p.setString('sel', sel);
    p.setStringList('custom', custom);
    p.setString('counts', jsonEncode(counts));
    notifyListeners();
  }

  void set(VoidCallback f) {
    f();
    _save();
  }

  void tap() {
    _roll();
    counts[sel] = count + 1;
    total++;
    today++;
    final done = roundDone;
    if (haptic) {
      if (done) {
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 180), HapticFeedback.heavyImpact);
      } else if (hapticLevel == 0) {
        HapticFeedback.lightImpact();
      } else if (hapticLevel == 1) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }
    if (soundOn) {
      if (done && doneSound) {
        sfx.complete(volume);
      } else {
        sfx.tap(soundType, volume);
      }
    }
    _save();
  }

  void undo() {
    if (count > 0) {
      counts[sel] = count - 1;
      if (total > 0) total--;
      if (today > 0) today--;
      _save();
    }
  }

  void reset() => set(() => counts[sel] = 0);

  void addCustom(String v) {
    if (v.isEmpty || all.contains(v)) return;
    set(() {
      custom.add(v);
      sel = v;
    });
  }

  void removeCustom(String v) => set(() {
        custom.remove(v);
        counts.remove(v);
        if (sel == v) sel = defaults.first;
      });

  void _rollWird() {
    final d = _day();
    if (d != wirdDay) {
      wirdDay = d;
      wirdRead = [];
      wirdManual = false;
    }
  }

  bool get wirdDone {
    _rollWird();
    return wirdManual || (wirdPages > 0 && wirdRead.length >= wirdPages);
  }

  int get wirdCount {
    _rollWird();
    return wirdManual ? wirdPages : min(wirdRead.length, wirdPages);
  }

  void markPage(int pg) {
    final was = wirdDone;
    if (!wirdRead.contains(pg)) wirdRead.add(pg);
    _save();
    if (!was && wirdDone) onWirdChanged?.call();
  }

  void markWirdDone() {
    wirdManual = true;
    _save();
    onWirdChanged?.call();
  }

  void saveWird(VoidCallback f) {
    f();
    _save();
    onWirdChanged?.call();
  }

  int _epochDay() => DateTime.now().difference(DateTime(2020)).inDays;

  /// يسجّل نتيجة تسميع آية: 0 إعادة، 1 جيد، 2 جيد جدًا، 3 ممتاز
  void recordMem(int surah, int ayah, int grade) {
    mem['$surah:$ayah'] = [grade, _epochDay()];
    _save();
  }

  int? memGrade(int surah, int ayah) => mem['$surah:$ayah']?[0];

  /// هل حان موعد مراجعة الآية؟ (فترات المراجعة تطول كلما أتقنتها)
  bool memDue(int surah, int ayah) {
    final e = mem['$surah:$ayah'];
    if (e == null) return false;
    const gaps = [0, 1, 3, 7];
    return _epochDay() - e[1] >= gaps[e[0].clamp(0, 3)];
  }

  void resetSettings() => set(() {
        haptic = true;
        hapticLevel = 1;
        soundOn = true;
        doneSound = true;
        soundType = 1;
        volume = 0.7;
        themeMode = 0;
        accent = 0;
        look = 2;
        skin = 0;
        textScale = 1.0;
        quranScale = 1.0;
        mushafPaper = 0;
        showFrame = true;
        readMode = 1;
        strict = 0;
        tMode = 0;
        tBars = true;
        tAuto = true;
        aRepeat = 0;
        aRate = 1.0;
      });

  void clearData() => set(() {
        mem.clear();
        counts.clear();
        total = 0;
        today = 0;
      });
}
