import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class City {
  final String name;
  final double lat;
  final double lng;
  const City(this.name, this.lat, this.lng);
}

const List<City> kCities = [
  City('دمشق', 33.5138, 36.2765),
  City('حلب', 36.2021, 37.1343),
  City('حمص', 34.7324, 36.7135),
  City('حماة', 35.1318, 36.7578),
  City('اللاذقية', 35.5317, 35.7915),
  City('طرطوس', 34.8950, 35.8866),
  City('إدلب', 35.9306, 36.6339),
  City('درعا', 32.6184, 36.1021),
  City('دير الزور', 35.3333, 40.1333),
  City('الرقة', 35.9500, 39.0167),
  City('الحسكة', 36.4930, 40.7475),
  City('القامشلي', 37.0500, 41.2167),
  City('السويداء', 32.7089, 36.5662),
  City('بيروت', 33.8938, 35.5018),
  City('عمّان', 31.9454, 35.9284),
  City('القدس', 31.7683, 35.2137),
  City('بغداد', 33.3152, 44.3661),
  City('القاهرة', 30.0444, 31.2357),
  City('الرياض', 24.7136, 46.6753),
  City('مكة المكرمة', 21.3891, 39.8579),
  City('إسطنبول', 41.0082, 28.9784),
];

class CalcMethod {
  final String name;
  final double fajrAngle;
  final double ishaAngle;
  final double ishaMinutes; // >0 means Isha = Maghrib + minutes
  const CalcMethod(this.name, this.fajrAngle, this.ishaAngle, this.ishaMinutes);
}

const List<CalcMethod> kMethods = [
  CalcMethod('رابطة العالم الإسلامي', 18.0, 17.0, 0),
  CalcMethod('الهيئة المصرية العامة', 19.5, 17.5, 0),
  CalcMethod('أم القرى - مكة', 18.5, 0, 90),
  CalcMethod('جامعة العلوم الإسلامية - كراتشي', 18.0, 18.0, 0),
  CalcMethod('أمريكا الشمالية ISNA', 15.0, 15.0, 0),
  CalcMethod('الشؤون الدينية التركية', 18.0, 17.0, 0),
];

class Settings {
  static int cityIndex = 0;
  static int methodIndex = 0;
  static bool asrHanafi = true;
  static bool adhanEnabled = true;
  static bool hifzReminderEnabled = false;
  static int hifzHour = 20;
  static int hifzMinute = 0;
  static double fontSize = 26;
  static Map<int, int> hifzProgress = {}; // surah number -> memorized ayahs

  static City get city => kCities[cityIndex];
  static CalcMethod get method => kMethods[methodIndex];

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    cityIndex = p.getInt('city') ?? 0;
    methodIndex = p.getInt('method') ?? 0;
    asrHanafi = p.getBool('asrHanafi') ?? true;
    adhanEnabled = p.getBool('adhan') ?? true;
    hifzReminderEnabled = p.getBool('hifzReminder') ?? false;
    hifzHour = p.getInt('hifzHour') ?? 20;
    hifzMinute = p.getInt('hifzMinute') ?? 0;
    fontSize = p.getDouble('fontSize') ?? 26;
    final raw = p.getString('hifzProgress');
    if (raw != null) {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      hifzProgress = m.map((k, v) => MapEntry(int.parse(k), v as int));
    }
  }

  static Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('city', cityIndex);
    await p.setInt('method', methodIndex);
    await p.setBool('asrHanafi', asrHanafi);
    await p.setBool('adhan', adhanEnabled);
    await p.setBool('hifzReminder', hifzReminderEnabled);
    await p.setInt('hifzHour', hifzHour);
    await p.setInt('hifzMinute', hifzMinute);
    await p.setDouble('fontSize', fontSize);
    await p.setString('hifzProgress',
        jsonEncode(hifzProgress.map((k, v) => MapEntry(k.toString(), v))));
  }
}

String toArabicDigits(Object n) {
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) {
    final i = int.tryParse(c);
    return i == null ? c : d[i];
  }).join();
}

String formatTime(DateTime t) {
  var h = t.hour % 12;
  if (h == 0) h = 12;
  final m = t.minute.toString().padLeft(2, '0');
  final suffix = t.hour < 12 ? 'ص' : 'م';
  return '${toArabicDigits(h)}:${toArabicDigits(m)} $suffix';
}
