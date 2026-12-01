import 'package:flutter/material.dart';
import 'store.dart';
import 'prayer.dart';

class HijriDate {
  final int year, month, day;
  const HijriDate(this.year, this.month, this.day);
}

const List<String> kHijriMonths = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'
];

const List<String> kGregMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];

// Kuwaiti arithmetic algorithm
HijriDate gregorianToHijri(int gy, int gm, int gd) {
  final t = ((gm - 14) / 12).truncate(); // C-style integer division
  final jd = (1461 * (gy + 4800 + t)) ~/ 4 +
      (367 * (gm - 2 - 12 * t)) ~/ 12 -
      (3 * ((gy + 4900 + t) / 100).floor()) ~/ 4 +
      gd -
      32075;
  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final hm = (24 * l) ~/ 709;
  final hd = l - (709 * hm) ~/ 24;
  final hy = 30 * n + j - 30;
  return HijriDate(hy, hm, hd);
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late int _year;
  late int _month;
  DateTime _selected = DateTime.now();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  void _move(int delta) {
    setState(() {
      _month += delta;
      if (_month < 1) {
        _month = 12;
        _year--;
      }
      if (_month > 12) {
        _month = 1;
        _year++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final first = DateTime(_year, _month, 1);
    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    // Monday = 1 ... Sunday = 7; grid starts Saturday for Arabic calendars
    final startOffset = (first.weekday + 1) % 7; // Sat=0
    final hFirst = gregorianToHijri(_year, _month, 1);
    final selHijri =
        gregorianToHijri(_selected.year, _selected.month, _selected.day);
    final selTimes = PrayerCalc.compute(_selected, Settings.city.lat,
        Settings.city.lng, Settings.method, Settings.asrHanafi);

    final cells = <Widget>[];
    for (var i = 0; i < startOffset; i++) {
      cells.add(const SizedBox());
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_year, _month, d);
      final h = gregorianToHijri(_year, _month, d);
      final isSel = date.year == _selected.year &&
          date.month == _selected.month &&
          date.day == _selected.day;
      final isToday = date.year == DateTime.now().year &&
          date.month == DateTime.now().month &&
          date.day == DateTime.now().day;
      cells.add(GestureDetector(
        onTap: () => setState(() => _selected = date),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSel
                ? const Color(0xFFC9A227)
                : isToday
                    ? const Color(0xFF14264A)
                    : null,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(toArabicDigits(d),
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isSel ? Colors.black : null)),
              Text(toArabicDigits(h.day),
                  style: TextStyle(
                      fontSize: 11,
                      color: isSel ? Colors.black54 : const Color(0xFFC9A227))),
            ],
          ),
        ),
      ));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
                icon: const Icon(Icons.arrow_back_ios),
                onPressed: () => _move(-1)),
            Column(
              children: [
                Text('${kGregMonths[_month - 1]} ${toArabicDigits(_year)}',
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.bold)),
                Text(
                    '${kHijriMonths[hFirst.month - 1]} ${toArabicDigits(hFirst.year)} هـ',
                    style: const TextStyle(color: Color(0xFFC9A227))),
              ],
            ),
            IconButton(
                icon: const Icon(Icons.arrow_forward_ios),
                onPressed: () => _move(1)),
          ],
        ),
        const Row(
          children: [
            _DayName('السبت'),
            _DayName('الأحد'),
            _DayName('الاثنين'),
            _DayName('الثلاثاء'),
            _DayName('الأربعاء'),
            _DayName('الخميس'),
            _DayName('الجمعة'),
          ],
        ),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: cells,
        ),
        const SizedBox(height: 16),
        Card(
          color: const Color(0xFF14264A),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '${toArabicDigits(_selected.day)} ${kGregMonths[_selected.month - 1]} ${toArabicDigits(_selected.year)} م',
                    style: const TextStyle(fontSize: 17)),
                Text(
                    'الموافق ${toArabicDigits(selHijri.day)} ${kHijriMonths[selHijri.month - 1]} ${toArabicDigits(selHijri.year)} هـ',
                    style: const TextStyle(
                        fontSize: 17, color: Color(0xFFC9A227))),
                const Divider(),
                ...selTimes.entries.map((e) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(e.key, style: const TextStyle(fontSize: 16)),
                          Text(formatTime(e.value),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayName extends StatelessWidget {
  final String t;
  const _DayName(this.t);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(t,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ),
    );
  }
}
