import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;
import 'store.dart';
import 'prayer.dart';

class NotifyService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _adhanChannel = AndroidNotificationChannel(
    'adhan_channel',
    'الأذان',
    description: 'تنبيهات الأذان عند دخول وقت الصلاة',
    importance: Importance.max,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('adhan'),
  );

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
        const InitializationSettings(android: androidInit));
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_adhanChannel);
    _ready = true;
  }

  static Future<void> requestPermissions() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  // Convert a local wall-clock DateTime into an absolute TZDateTime instant.
  static tz.TZDateTime _instant(DateTime local) {
    final utc = local.subtract(local.timeZoneOffset);
    return tz.TZDateTime.utc(
        utc.year, utc.month, utc.day, utc.hour, utc.minute, utc.second);
  }

  static Future<void> _schedule(int id, String title, String body,
      DateTime when, bool adhanSound) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        adhanSound ? 'adhan_channel' : 'reminder_channel',
        adhanSound ? 'الأذان' : 'التذكيرات',
        channelDescription:
            adhanSound ? 'تنبيهات الأذان' : 'تذكير حفظ القرآن',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: adhanSound
            ? const RawResourceAndroidNotificationSound('adhan')
            : null,
      ),
    );
    try {
      await _plugin.zonedSchedule(id, title, body, _instant(when), details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);
    } catch (_) {
      await _plugin.zonedSchedule(id, title, body, _instant(when), details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);
    }
  }

  static Future<void> scheduleAdhan() async {
    await init();
    await cancelAdhan();
    if (!Settings.adhanEnabled) return;
    final now = DateTime.now();
    const names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    for (var day = 0; day < 7; day++) {
      final date = now.add(Duration(days: day));
      final times = PrayerCalc.compute(date, Settings.city.lat,
          Settings.city.lng, Settings.method, Settings.asrHanafi);
      for (var i = 0; i < names.length; i++) {
        final t = times[names[i]]!;
        if (t.isAfter(now)) {
          await _schedule(1000 + day * 10 + i, 'حان الآن وقت صلاة ${names[i]}',
              'الأذان - ${Settings.city.name}', t, true);
        }
      }
    }
  }

  static Future<void> cancelAdhan() async {
    await init();
    for (var day = 0; day < 7; day++) {
      for (var i = 0; i < 5; i++) {
        await _plugin.cancel(1000 + day * 10 + i);
      }
    }
  }

  static Future<void> testAdhan() async {
    await init();
    await _plugin.show(
      999,
      'اختبار الأذان',
      'هذا صوت الأذان الذي سيُشغَّل عند كل صلاة',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'adhan_channel',
          'الأذان',
          channelDescription: 'تنبيهات الأذان عند دخول وقت الصلاة',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('adhan'),
        ),
      ),
    );
  }

  static Future<void> scheduleHifzReminder() async {
    await init();
    await _plugin.cancel(2000);
    if (!Settings.hifzReminderEnabled) return;
    final now = DateTime.now();
    var when = DateTime(
        now.year, now.month, now.day, Settings.hifzHour, Settings.hifzMinute);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        'reminder_channel',
        'التذكيرات',
        channelDescription: 'تذكير حفظ القرآن',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
      ),
    );
    try {
      await _plugin.zonedSchedule(
          2000, 'وقت حفظ القرآن 📖', 'لا تنسَ ورد الحفظ اليومي', _instant(when),
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time);
    } catch (_) {
      await _plugin.zonedSchedule(
          2000, 'وقت حفظ القرآن 📖', 'لا تنسَ ورد الحفظ اليومي', _instant(when),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time);
    }
  }
}
