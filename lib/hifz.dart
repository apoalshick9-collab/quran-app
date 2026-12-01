import 'package:flutter/material.dart';
import 'store.dart';
import 'quran.dart';
import 'notify.dart';

class HifzPage extends StatefulWidget {
  const HifzPage({super.key});

  @override
  State<HifzPage> createState() => _HifzPageState();
}

class _HifzPageState extends State<HifzPage> {
  Future<void> _save() async {
    await Settings.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Surah>>(
      future: QuranData.load(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final surahs = snap.data!;
        final totalMemorized = Settings.hifzProgress.values
            .fold<int>(0, (a, b) => a + b);
        const totalAyahs = 6236;

        Surah? nextSurah;
        for (final s in surahs) {
          if ((Settings.hifzProgress[s.number] ?? 0) < s.ayahs.length) {
            nextSurah = s;
            break;
          }
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: const Color(0xFF14264A),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تقدّم الحفظ',
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: totalMemorized / totalAyahs,
                      color: const Color(0xFFC9A227),
                      minHeight: 10,
                    ),
                    const SizedBox(height: 8),
                    Text(
                        'حفظت ${toArabicDigits(totalMemorized)} آية من ${toArabicDigits(totalAyahs)} '
                        '(${toArabicDigits((totalMemorized / totalAyahs * 100).toStringAsFixed(1))}٪)'),
                    if (nextSurah != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'وردك التالي: سورة ${nextSurah.name} من الآية '
                        '${toArabicDigits((Settings.hifzProgress[nextSurah.number] ?? 0) + 1)}',
                        style:
                            const TextStyle(color: Color(0xFFC9A227)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('مذكّر الحفظ اليومي'),
                    subtitle: const Text('إشعار يومي في الوقت الذي تختاره'),
                    value: Settings.hifzReminderEnabled,
                    onChanged: (v) async {
                      Settings.hifzReminderEnabled = v;
                      await Settings.save();
                      if (v) await NotifyService.requestPermissions();
                      await NotifyService.scheduleHifzReminder();
                      setState(() {});
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.alarm),
                    title: const Text('وقت التذكير'),
                    trailing: Text(
                        '${toArabicDigits(Settings.hifzHour.toString().padLeft(2, '0'))}:${toArabicDigits(Settings.hifzMinute.toString().padLeft(2, '0'))}',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    onTap: () async {
                      final t = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                            hour: Settings.hifzHour,
                            minute: Settings.hifzMinute),
                      );
                      if (t != null) {
                        Settings.hifzHour = t.hour;
                        Settings.hifzMinute = t.minute;
                        await Settings.save();
                        await NotifyService.scheduleHifzReminder();
                        setState(() {});
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('السور',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...surahs.map((s) {
              final done = Settings.hifzProgress[s.number] ?? 0;
              final total = s.ayahs.length;
              return Card(
                child: ExpansionTile(
                  title: Text('سورة ${s.name}'),
                  subtitle: Text(
                      'حفظت ${toArabicDigits(done)} من ${toArabicDigits(total)} آية'),
                  trailing: done >= total
                      ? const Icon(Icons.check_circle,
                          color: Color(0xFFC9A227))
                      : null,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: done > 0
                                ? () {
                                    Settings.hifzProgress[s.number] = done - 1;
                                    _save();
                                  }
                                : null,
                          ),
                          Expanded(
                            child: Slider(
                              value: done.toDouble(),
                              min: 0,
                              max: total.toDouble(),
                              divisions: total,
                              label: toArabicDigits(done),
                              onChanged: (v) => setState(() =>
                                  Settings.hifzProgress[s.number] =
                                      v.round()),
                              onChangeEnd: (_) => _save(),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: done < total
                                ? () {
                                    Settings.hifzProgress[s.number] = done + 1;
                                    _save();
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Settings.hifzProgress[s.number] = total;
                        _save();
                      },
                      child: const Text('أتممت حفظ السورة ✓'),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
