import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'store.dart';
import 'hijri.dart';
import 'notify.dart';

class PrayerCalc {
  static double _dtr(double d) => d * pi / 180;
  static double _rtd(double r) => r * 180 / pi;
  static double _sin(double d) => sin(_dtr(d));
  static double _cos(double d) => cos(_dtr(d));
  static double _tan(double d) => tan(_dtr(d));
  static double _asin(double x) => _rtd(asin(x));
  static double _acos(double x) => _rtd(acos(x));
  static double _atan(double x) => _rtd(atan(x));
  static double _atan2(double y, double x) => _rtd(atan2(y, x));
  static double _fix(double a, double b) => a - b * (a / b).floor();

  static double _julian(int y, int m, int d) {
    var yy = y, mm = m;
    if (mm <= 2) {
      yy -= 1;
      mm += 12;
    }
    final a = (yy / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (yy + 4716)).floor() +
        (30.6001 * (mm + 1)).floor() +
        d +
        b -
        1524.5;
  }

  // returns [declination degrees, equation of time hours]
  static List<double> _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _atan2(_cos(e) * _sin(l), _cos(l)) / 15;
    final decl = _asin(_sin(e) * _sin(l));
    final eqt = q / 15 - _fix(ra, 24);
    return [decl, eqt];
  }

  static Map<String, DateTime> compute(
      DateTime date, double lat, double lng, CalcMethod method,
      bool asrHanafi) {
    final jd = _julian(date.year, date.month, date.day) - lng / 360;
    final tz = date.timeZoneOffset.inMinutes / 60.0;

    double midDay(double jdT) => _fix(12 - _sunPosition(jdT)[1], 24);

    double angleTime(double angle, double jdT, bool ccw) {
      final decl = _sunPosition(jdT)[0];
      final t = (1 / 15) *
          _acos((-_sin(angle) - _sin(decl) * _sin(lat)) /
              (_cos(decl) * _cos(lat)));
      return midDay(jdT) + (ccw ? -t : t);
    }

    double asrTime(int factor, double jdT) {
      final decl = _sunPosition(jdT)[0];
      final angle = -_atan(1 / (factor + _tan((lat - decl).abs())));
      return angleTime(angle, jdT, false);
    }

    final fajr = angleTime(method.fajrAngle, jd + 0.25, true);
    final sunrise = angleTime(0.833, jd + 0.25, true);
    final dhuhr = midDay(jd + 0.5);
    final asr = asrTime(asrHanafi ? 2 : 1, jd + 0.75);
    final maghrib = angleTime(0.833, jd + 0.75, false);
    final isha = method.ishaMinutes > 0
        ? maghrib + method.ishaMinutes / 60.0
        : angleTime(method.ishaAngle, jd + 0.75, false);

    DateTime toDT(double hours) {
      var h = _fix(hours + tz - lng / 15, 24);
      final hh = h.floor();
      final mm = ((h - hh) * 60).round();
      var base = DateTime(date.year, date.month, date.day, hh, 0);
      if (mm >= 60) {
        base = base.add(const Duration(hours: 1));
        return base;
      }
      return base.add(Duration(minutes: mm));
    }

    return {
      'الفجر': toDT(fajr),
      'الشروق': toDT(sunrise),
      'الظهر': toDT(dhuhr),
      'العصر': toDT(asr),
      'المغرب': toDT(maghrib),
      'العشاء': toDT(isha),
    };
  }
}

class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});

  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
        const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _changed() async {
    await Settings.save();
    await NotifyService.scheduleAdhan();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final times = PrayerCalc.compute(
        now, Settings.city.lat, Settings.city.lng, Settings.method,
        Settings.asrHanafi);
    final hijri = gregorianToHijri(now.year, now.month, now.day);

    String nextName = 'الفجر';
    DateTime? nextTime;
    for (final e in times.entries) {
      if (e.key == 'الشروق') continue;
      if (e.value.isAfter(now)) {
        nextName = e.key;
        nextTime = e.value;
        break;
      }
    }
    if (nextTime == null) {
      final tomorrow = PrayerCalc.compute(now.add(const Duration(days: 1)),
          Settings.city.lat, Settings.city.lng, Settings.method,
          Settings.asrHanafi);
      nextTime = tomorrow['الفجر'];
    }
    final diff = nextTime!.difference(now);
    final countdown =
        '${toArabicDigits(diff.inHours)}:${toArabicDigits((diff.inMinutes % 60).toString().padLeft(2, '0'))}:${toArabicDigits((diff.inSeconds % 60).toString().padLeft(2, '0'))}';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFF14264A),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text('📍 ${Settings.city.name}',
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                    '${toArabicDigits(hijri.day)} ${kHijriMonths[hijri.month - 1]} ${toArabicDigits(hijri.year)} هـ',
                    style: const TextStyle(
                        fontSize: 18, color: Color(0xFFC9A227))),
                const SizedBox(height: 10),
                Text('الصلاة القادمة: $nextName',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text('بعد $countdown',
                    style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...times.entries.map((e) => Card(
              child: ListTile(
                leading: Icon(
                  e.key == nextName
                      ? Icons.notifications_active
                      : Icons.access_time,
                  color: e.key == nextName
                      ? const Color(0xFFC9A227)
                      : null,
                ),
                title: Text(e.key, style: const TextStyle(fontSize: 18)),
                trailing: Text(formatTime(e.value),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            )),
        const SizedBox(height: 16),
        const Text('الإعدادات',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<int>(
          value: Settings.cityIndex,
          decoration: const InputDecoration(
              labelText: 'المدينة', border: OutlineInputBorder()),
          items: List.generate(
              kCities.length,
              (i) => DropdownMenuItem(
                  value: i, child: Text(kCities[i].name))),
          onChanged: (v) {
            if (v == null) return;
            Settings.cityIndex = v;
            _changed();
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          value: Settings.methodIndex,
          decoration: const InputDecoration(
              labelText: 'طريقة الحساب', border: OutlineInputBorder()),
          items: List.generate(
              kMethods.length,
              (i) => DropdownMenuItem(
                  value: i, child: Text(kMethods[i].name))),
          onChanged: (v) {
            if (v == null) return;
            Settings.methodIndex = v;
            _changed();
          },
        ),
        SwitchListTile(
          title: const Text('العصر حسب المذهب الحنفي'),
          subtitle: const Text('إيقافه يعني الحساب الشافعي'),
          value: Settings.asrHanafi,
          onChanged: (v) {
            Settings.asrHanafi = v;
            _changed();
          },
        ),
        SwitchListTile(
          title: const Text('المؤذن (الأذان عند كل صلاة)'),
          subtitle: const Text('يُجدوَل للأيام السبعة القادمة عند فتح التطبيق'),
          value: Settings.adhanEnabled,
          onChanged: (v) async {
            Settings.adhanEnabled = v;
            await Settings.save();
            if (v) {
              await NotifyService.requestPermissions();
              await NotifyService.scheduleAdhan();
            } else {
              await NotifyService.cancelAdhan();
            }
            setState(() {});
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.volume_up),
          label: const Text('اختبار صوت الأذان'),
          onPressed: () async {
            await NotifyService.requestPermissions();
            await NotifyService.testAdhan();
          },
        ),
      ],
    );
  }
}
