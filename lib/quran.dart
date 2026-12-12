import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';

class Ayah {
  final String text;
  final int juz, page;
  const Ayah(this.text, this.juz, this.page);
}

class Surah {
  final int n;
  final String name;
  final bool meccan;
  final List<Ayah> ayahs;
  const Surah(this.n, this.name, this.meccan, this.ayahs);
}

class QuranData {
  static List<Surah>? _mem;
  static List<Surah>? get cached => _mem;

  static Future<List<Surah>> load() async {
    if (_mem != null) return _mem!;
    final raw = await rootBundle.loadString('assets/quran.json');
    final list = jsonDecode(raw) as List;
    _mem = [
      for (final s in list)
        Surah(
          s['n'] as int,
          s['name'] as String,
          s['m'] == 1,
          [for (final a in s['a'] as List) Ayah(a[0] as String, a[1] as int, a[2] as int)],
        ),
    ];
    return _mem!;
  }

  static List<List<(int, int)>>? _pages;

  /// فهرس صفحات المصحف: لكل صفحة قائمة (رقم السورة-1، رقم الآية-1)
  static Future<List<List<(int, int)>>> pages() async {
    if (_pages != null) return _pages!;
    final ss = await load();
    final out = List.generate(606, (_) => <(int, int)>[]);
    for (var si = 0; si < ss.length; si++) {
      for (var ai = 0; ai < ss[si].ayahs.length; ai++) {
        final p = ss[si].ayahs[ai].page;
        if (p >= 1 && p <= 605) out[p].add((si, ai));
      }
    }
    _pages = out;
    return out;
  }
}

String ar(int n) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}

final _diac = RegExp('[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]');

String norm(String s) {
  var t = s.replaceAll(_diac, '');
  t = t
      .replaceAll(RegExp('[\u0671\u0622\u0623\u0625]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  t = t.replaceAll(RegExp('[^\u0621-\u064A ]'), ' ');
  return t.replaceAll(RegExp(r'\s+'), ' ').trim();
}

const _conf = {
  'سص', 'صس', 'ضد', 'دض', 'طت', 'تط', 'ظذ', 'ذظ', 'ذز', 'زذ', 'ثس', 'سث', 'ثت', 'تث',
  'قك', 'كق', 'حه', 'هح', 'عا', 'اع', 'عء', 'ءع', 'ءا', 'اء', 'غع', 'عغ', 'ظض', 'ضظ', 'ثز', 'زث',
};

/// مسافة تحرير موزونة: الحروف المتقاربة نطقًا تكلّف أقل
double lev(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length.toDouble();
  if (b.isEmpty) return a.length.toDouble();
  var prev = List<double>.generate(b.length + 1, (i) => i.toDouble());
  for (var i = 1; i <= a.length; i++) {
    final cur = List<double>.filled(b.length + 1, 0);
    cur[0] = i.toDouble();
    for (var j = 1; j <= b.length; j++) {
      final x = a[i - 1], y = b[j - 1];
      final c = x == y ? 0.0 : (_conf.contains('$x$y') ? 0.4 : 1.0);
      cur[j] = min(min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + c);
    }
    prev = cur;
  }
  return prev[b.length];
}

final Set<int> _confCodes = {for (final p in _conf) p.codeUnitAt(0) * 65536 + p.codeUnitAt(1)};
bool confPair(int x, int y) => _confCodes.contains(x * 65536 + y);

double strSim(String a, String b) {
  if (a == b) return 1;
  final m = max(a.length, b.length);
  return m == 0 ? 1 : 1 - lev(a, b) / m;
}

/// نسبة تطابق ما سمعه الجهاز مع نص الآية (0..1)
double matchScore(String expected, String heard) {
  final e = norm(expected).split(' ').where((w) => w.isNotEmpty).toList();
  final h = norm(heard).split(' ').where((w) => w.isNotEmpty).toList();
  if (e.isEmpty || h.isEmpty) return 0;
  final d = List.generate(e.length + 1, (_) => List<double>.filled(h.length + 1, 0));
  for (var i = 1; i <= e.length; i++) {
    d[i][0] = i.toDouble();
  }
  for (var j = 1; j <= h.length; j++) {
    d[0][j] = j.toDouble();
  }
  for (var i = 1; i <= e.length; i++) {
    for (var j = 1; j <= h.length; j++) {
      final sim = strSim(e[i - 1], h[j - 1]);
      final sub = sim >= 0.5 ? 1 - sim : 1.0;
      d[i][j] = min(d[i - 1][j - 1] + sub, min(d[i - 1][j] + 1, d[i][j - 1] + 1));
    }
  }
  return (1 - d[e.length][h.length] / max(e.length, h.length)).clamp(0.0, 1.0).toDouble();
}

String gradeOf(double s) {
  if (s < 0.5) return 'إعادة';
  if (s < 0.7) return 'جيد';
  if (s < 0.87) return 'جيد جدًا';
  return 'ممتاز';
}
