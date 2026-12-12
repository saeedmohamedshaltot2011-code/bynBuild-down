import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'prayer.dart';
import 'quran.dart';
import 'store.dart';

class Notifier {
  static final FlutterLocalNotificationsPlugin _p = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'wird',
      'الورد اليومي',
      channelDescription: 'تذكير بقراءة الورد اليومي',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static const NotificationDetails _prayerDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'prayer',
      'مواقيت الصلاة',
      channelDescription: 'تنبيهات دخول وقت الصلاة',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static const NotificationDetails _remindDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'remind',
      'تذكيرات الأذكار',
      channelDescription: 'تذكير بأذكار الصباح والمساء والنوم',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<void> init() async {
    if (_ready) return;
    await _p.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _ready = true;
  }

  static Future<bool> requestPermission() async {
    try {
      await init();
      final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await a?.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// يجدول إشعارًا يوميًا؛ إذا أُنجز ورد اليوم يبدأ من الغد فلا يصل إشعار اليوم.
  static Future<void> schedule(Store s) async {
    try {
      await init();
      await _p.cancel(1);
      if (!s.wirdOn) return;
      final now = DateTime.now();
      var t = DateTime(now.year, now.month, now.day, s.wirdHour, s.wirdMinute);
      if (s.wirdDone || !t.isAfter(now)) {
        t = DateTime(now.year, now.month, now.day + 1, s.wirdHour, s.wirdMinute);
      }
      final when = tz.TZDateTime.from(t.toUtc(), tz.UTC);
      await _p.zonedSchedule(
        1,
        'حان وقت وردك اليومي',
        'لم تقرأ وردك اليوم بعد (${ar(s.wirdPages)} صفحة). تقبّل الله منك.',
        when,
        _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }

  static Future<void> test() async {
    try {
      await init();
      await _p.show(2, 'المسبحة', 'هذا إشعار تجريبي للورد اليومي', _details);
    } catch (_) {}
  }

  /// يجدول تذكيرًا يوميًا (أو أسبوعيًا إن حُدّد weekday: 1 = الإثنين ... 7 = الأحد)
  static Future<void> daily(int id, String title, String body, int h, int m, {int? weekday}) async {
    try {
      await init();
      await _p.cancel(id);
      final now = DateTime.now();
      var t = DateTime(now.year, now.month, now.day, h, m);
      if (weekday != null) {
        while (t.weekday != weekday || !t.isAfter(now)) {
          t = DateTime(t.year, t.month, t.day + 1, h, m);
        }
      } else if (!t.isAfter(now)) {
        t = DateTime(now.year, now.month, now.day + 1, h, m);
      }
      final when = tz.TZDateTime.from(t.toUtc(), tz.UTC);
      await _p.zonedSchedule(
        id,
        title,
        body,
        when,
        _remindDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents:
            weekday == null ? DateTimeComponents.time : DateTimeComponents.dayOfWeekAndTime,
      );
    } catch (_) {}
  }

  static Future<void> cancel(int id) async {
    try {
      await init();
      await _p.cancel(id);
    } catch (_) {}
  }

  /// تنبيهات أوقات الصلاة للأيام السبعة القادمة
  static Future<void> schedulePrayers(Store s) async {
    try {
      await init();
      for (var id = 1000; id < 1070; id++) {
        await _p.cancel(id);
      }
      if (!(s.p.getBool('pnotif') ?? false)) return;
      final now = DateTime.now();
      final city = cities[prayerCfg(s).city].name;
      const idx = [0, 2, 3, 4, 5];
      for (var d = 0; d < 7; d++) {
        final list = prayerList(s, now.add(Duration(days: d)));
        for (var k = 0; k < 5; k++) {
          final it = list[idx[k]];
          if (!it.time.isAfter(now)) continue;
          final when = tz.TZDateTime.from(it.time.toUtc(), tz.UTC);
          await _p.zonedSchedule(
            1000 + d * 10 + k,
            'حان وقت صلاة ${it.name}',
            'حسب توقيت $city',
            when,
            _prayerDetails,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }
    } catch (_) {}
  }
}
