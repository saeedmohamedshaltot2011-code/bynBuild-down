import 'dart:math';
import 'quran.dart' show ar;
import 'store.dart';

class City {
  final String name;
  final double lat, lng;
  const City(this.name, this.lat, this.lng);
}

const cities = <City>[
  City('القاهرة', 30.0444, 31.2357),
  City('الإسكندرية', 31.2001, 29.9187),
  City('الجيزة', 30.0131, 31.2089),
  City('المنصورة', 31.0409, 31.3785),
  City('طنطا', 30.7865, 31.0004),
  City('الزقازيق', 30.5877, 31.5020),
  City('بورسعيد', 31.2653, 32.3019),
  City('السويس', 29.9668, 32.5498),
  City('الإسماعيلية', 30.5965, 32.2715),
  City('دمياط', 31.4165, 31.8133),
  City('كفر الشيخ', 31.1107, 30.9388),
  City('دمنهور', 31.0341, 30.4682),
  City('شبين الكوم', 30.5972, 30.9876),
  City('بنها', 30.4660, 31.1848),
  City('بني سويف', 29.0661, 31.0994),
  City('الفيوم', 29.3084, 30.8428),
  City('المنيا', 28.1099, 30.7503),
  City('أسيوط', 27.1809, 31.1837),
  City('سوهاج', 26.5591, 31.6948),
  City('قنا', 26.1551, 32.7160),
  City('الأقصر', 25.6872, 32.6396),
  City('أسوان', 24.0889, 32.8998),
  City('الغردقة', 27.2579, 33.8116),
  City('شرم الشيخ', 27.9158, 34.3300),
  City('مرسى مطروح', 31.3543, 27.2373),
  City('العريش', 31.1316, 33.7984),
  City('الخارجة', 25.4390, 30.5586),
  City('مكة المكرمة', 21.3891, 39.8579),
  City('المدينة المنورة', 24.5247, 39.5692),
  City('الرياض', 24.7136, 46.6753),
  City('جدة', 21.4858, 39.1925),
  City('الدمام', 26.4207, 50.0888),
  City('دبي', 25.2048, 55.2708),
  City('أبوظبي', 24.4539, 54.3773),
  City('الكويت', 29.3759, 47.9774),
  City('الدوحة', 25.2854, 51.5310),
  City('المنامة', 26.2285, 50.5860),
  City('مسقط', 23.5880, 58.3829),
  City('عمّان', 31.9454, 35.9284),
  City('القدس', 31.7683, 35.2137),
  City('بيروت', 33.8938, 35.5018),
  City('دمشق', 33.5138, 36.2765),
  City('بغداد', 33.3152, 44.3661),
  City('الخرطوم', 15.5007, 32.5599),
  City('طرابلس', 32.8872, 13.1913),
  City('تونس', 36.8065, 10.1815),
  City('الجزائر', 36.7538, 3.0588),
  City('الرباط', 34.0209, -6.8416),
  City('صنعاء', 15.3694, 44.1910),
  City('إسطنبول', 41.0082, 28.9784),
  City('لندن', 51.5074, -0.1278),
  City('نيويورك', 40.7128, -74.0060),
];

class CalcMethod {
  final String name;
  final double fajr, isha;
  final int ishaMin;
  const CalcMethod(this.name, this.fajr, this.isha, this.ishaMin);
}

const methods = <CalcMethod>[
  CalcMethod('الهيئة المصرية العامة للمساحة', 19.5, 17.5, 0),
  CalcMethod('أم القرى (مكة المكرمة)', 18.5, 0, 90),
  CalcMethod('رابطة العالم الإسلامي', 18, 17, 0),
  CalcMethod('جامعة العلوم الإسلامية - كراتشي', 18, 18, 0),
  CalcMethod('أمريكا الشمالية (ISNA)', 15, 15, 0),
  CalcMethod('الكويت', 18, 17.5, 0),
  CalcMethod('قطر', 18, 0, 90),
];

class PrayerItem {
  final String name;
  final DateTime time;
  const PrayerItem(this.name, this.time);
}

class PrayerCfg {
  final int city, method;
  final bool hanafi;
  final List<int> off;
  const PrayerCfg(this.city, this.method, this.hanafi, this.off);
}

PrayerCfg prayerCfg(Store s) {
  final raw = (s.p.getStringList('poff') ?? <String>[]).map((e) => int.tryParse(e) ?? 0).toList();
  while (raw.length < 5) {
    raw.add(0);
  }
  return PrayerCfg(
    (s.p.getInt('city') ?? 0).clamp(0, cities.length - 1),
    (s.p.getInt('pmethod') ?? 0).clamp(0, methods.length - 1),
    s.p.getBool('hanafi') ?? false,
    raw,
  );
}

int hijriAdjust(Store s) => s.p.getInt('hadj') ?? 0;

// ---------- حساب فلكي لأوقات الصلاة ----------
double _rtd(double r) => r * 180 / pi;
double _dtr(double d) => d * pi / 180;
double _sin(double d) => sin(_dtr(d));
double _cos(double d) => cos(_dtr(d));
double _tan(double d) => tan(_dtr(d));
double _asin(double x) => _rtd(asin(x));
double _acos(double x) => _rtd(acos(x));

double _fix(double a, double m) {
  var r = a - m * (a / m).floorToDouble();
  if (r < 0) r += m;
  return r;
}

double fixHour(double a) => _fix(a, 24);

double _julian(int y, int m, int d) {
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524.5;
}

List<double> _sunPos(double jd) {
  final dd = jd - 2451545.0;
  final g = _fix(357.529 + 0.98560028 * dd, 360);
  final q = _fix(280.459 + 0.98564736 * dd, 360);
  final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
  final e = 23.439 - 0.00000036 * dd;
  final ra = _rtd(atan2(_cos(e) * _sin(l), _cos(l))) / 15;
  final eqt = q / 15 - fixHour(ra);
  final decl = _asin(_sin(e) * _sin(l));
  return [decl, eqt];
}

/// الفجر، الشروق، الظهر، العصر، المغرب، العشاء (بالساعات بالتوقيت المحلي للجهاز)
List<double> computePrayerHours(DateTime date, double lat, double lng, CalcMethod m,
    {bool hanafi = false}) {
  final tz = DateTime(date.year, date.month, date.day, 12).timeZoneOffset.inMinutes / 60.0;
  final jd = _julian(date.year, date.month, date.day) - lng / (15 * 24);
  double mid(double t) => fixHour(12 - _sunPos(jd + t)[1]);
  double sat(double angle, double t, {bool ccw = false}) {
    final decl = _sunPos(jd + t)[0];
    final noon = mid(t);
    final x = ((-_sin(angle) - _sin(decl) * _sin(lat)) / (_cos(decl) * _cos(lat)))
        .clamp(-1.0, 1.0)
        .toDouble();
    final v = _acos(x) / 15;
    return noon + (ccw ? -v : v);
  }

  double asr(double f, double t) {
    final decl = _sunPos(jd + t)[0];
    final ang = -_rtd(atan(1 / (f + _tan((lat - decl).abs()))));
    return sat(ang, t);
  }

  var fajr = 5.0, sunrise = 6.0, dhuhr = 12.0, asrT = 13.0, sunset = 18.0, isha = 18.0;
  for (var i = 0; i < 2; i++) {
    final pf = fajr / 24, ps = sunrise / 24, pd = dhuhr / 24;
    final pa = asrT / 24, pss = sunset / 24, pis = isha / 24;
    fajr = sat(m.fajr, pf, ccw: true);
    sunrise = sat(0.833, ps, ccw: true);
    dhuhr = mid(pd);
    asrT = asr(hanafi ? 2.0 : 1.0, pa);
    sunset = sat(0.833, pss);
    isha = sat(m.isha, pis);
  }
  final adj = tz - lng / 15;
  final mag = sunset + adj;
  final ishaT = m.ishaMin > 0 ? mag + m.ishaMin / 60 : isha + adj;
  return [fajr + adj, sunrise + adj, dhuhr + adj, asrT + adj, mag, ishaT];
}

const prayerNames = ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];

List<PrayerItem> prayerList(Store s, DateTime day) {
  final cfg = prayerCfg(s);
  final c = cities[cfg.city];
  final m = methods[cfg.method];
  final h = computePrayerHours(day, c.lat, c.lng, m, hanafi: cfg.hanafi);
  const offIdx = [0, -1, 1, 2, 3, 4];
  final base = DateTime(day.year, day.month, day.day);
  return [
    for (var i = 0; i < 6; i++)
      PrayerItem(
        prayerNames[i],
        base.add(Duration(
            minutes: (fixHour(h[i]) * 60).round() + (offIdx[i] >= 0 ? cfg.off[offIdx[i]] : 0))),
      ),
  ];
}

/// الصلاة القادمة (الشروق لا يُحسب صلاة)
PrayerItem nextPrayer(Store s, DateTime now) {
  for (final p in prayerList(s, now)) {
    if (p.name != 'الشروق' && p.time.isAfter(now)) return p;
  }
  return prayerList(s, now.add(const Duration(days: 1))).first;
}

// ---------- القبلة ----------
double qiblaBearing(double lat, double lng) {
  final p2 = _dtr(21.4225), p1 = _dtr(lat), dl = _dtr(39.8262 - lng);
  final y = sin(dl) * cos(p2);
  final x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl);
  return (_rtd(atan2(y, x)) + 360) % 360;
}

double distanceToKaabaKm(double lat, double lng) {
  const r = 6371.0;
  final dLat = _dtr(21.4225 - lat), dLng = _dtr(39.8262 - lng);
  final a = pow(sin(dLat / 2), 2) + cos(_dtr(lat)) * cos(_dtr(21.4225)) * pow(sin(dLng / 2), 2);
  return 2 * r * asin(sqrt(a.toDouble()));
}

// ---------- تنسيق ----------
String fmtClock(DateTime t) {
  final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${ar(h12)}:${ar(t.minute).padLeft(2, '٠')} ${t.hour < 12 ? 'ص' : 'م'}';
}

String fmtCountdown(Duration d) {
  final t = d.isNegative ? Duration.zero : d;
  final h = t.inHours, m = t.inMinutes % 60, s = t.inSeconds % 60;
  return '${ar(h).padLeft(2, '٠')}:${ar(m).padLeft(2, '٠')}:${ar(s).padLeft(2, '٠')}';
}
