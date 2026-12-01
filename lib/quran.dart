import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'store.dart';

class Surah {
  final int number;
  final String name;
  final List<String> ayahs;
  final List<String> normalized;
  Surah(this.number, this.name, this.ayahs)
      : normalized = ayahs.map(normalizeArabic).toList();
}

class QuranData {
  static List<Surah>? _cache;
  static Future<List<Surah>> load() async {
    if (_cache != null) return _cache!;
    final raw = await rootBundle.loadString('assets/data/quran.json');
    final list = jsonDecode(raw) as List<dynamic>;
    _cache = list.map((e) {
      final m = e as Map<String, dynamic>;
      return Surah(m['n'] as int, m['name'] as String,
          (m['ayahs'] as List<dynamic>).map((a) => a as String).toList());
    }).toList();
    return _cache!;
  }
}

final _diacritics = RegExp(r'[\u064B-\u0652\u0670\u0653-\u0655\u06D6-\u06ED\u0640]');

String normalizeArabic(String s) {
  var t = s.replaceAll(_diacritics, '');
  t = t.replaceAll(RegExp(r'[إأآٱ]'), 'ا');
  t = t.replaceAll('ى', 'ي');
  t = t.replaceAll('ة', 'ه');
  t = t.replaceAll('ؤ', 'و');
  t = t.replaceAll('ئ', 'ي');
  return t;
}

const String kBismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

class SurahListPage extends StatelessWidget {
  const SurahListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Surah>>(
      future: QuranData.load(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final surahs = snap.data!;
        return ListView.builder(
          itemCount: surahs.length,
          itemBuilder: (context, i) {
            final s = surahs[i];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFC9A227),
                foregroundColor: Colors.black,
                child: Text(toArabicDigits(s.number),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              title: Text('سورة ${s.name}',
                  style: const TextStyle(fontSize: 18)),
              subtitle:
                  Text('آياتها ${toArabicDigits(s.ayahs.length)}'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ReaderPage(surah: s)),
              ),
            );
          },
        );
      },
    );
  }
}

class ReaderPage extends StatefulWidget {
  final Surah surah;
  const ReaderPage({super.key, required this.surah});

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  @override
  Widget build(BuildContext context) {
    final s = widget.surah;
    final spans = <TextSpan>[];
    for (var i = 0; i < s.ayahs.length; i++) {
      spans.add(TextSpan(text: '${s.ayahs[i]} '));
      spans.add(TextSpan(
        text: '﴿${toArabicDigits(i + 1)}﴾ ',
        style: const TextStyle(
            color: Color(0xFFC9A227), fontWeight: FontWeight.bold),
      ));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${s.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_decrease),
            onPressed: () => setState(() {
              Settings.fontSize =
                  (Settings.fontSize - 2).clamp(18, 44).toDouble();
              Settings.save();
            }),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase),
            onPressed: () => setState(() {
              Settings.fontSize =
                  (Settings.fontSize + 2).clamp(18, 44).toDouble();
              Settings.save();
            }),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (s.number != 1 && s.number != 9)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  kBismillah,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'ScheherazadeNew',
                    fontSize: Settings.fontSize + 4,
                    color: const Color(0xFFC9A227),
                  ),
                ),
              ),
            Text.rich(
              TextSpan(children: spans),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: Settings.fontSize,
                height: 2.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchResult {
  final Surah surah;
  final int ayahIndex;
  SearchResult(this.surah, this.ayahIndex);
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  List<Surah>? _surahs;
  List<SearchResult> _results = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    QuranData.load().then((s) => setState(() => _surahs = s));
  }

  void _runSearch(String q) {
    _query = q;
    final nq = normalizeArabic(q.trim());
    if (nq.length < 2 || _surahs == null) {
      setState(() => _results = []);
      return;
    }
    final out = <SearchResult>[];
    for (final s in _surahs!) {
      for (var i = 0; i < s.normalized.length; i++) {
        if (s.normalized[i].contains(nq)) {
          out.add(SearchResult(s, i));
          if (out.length >= 300) break;
        }
      }
      if (out.length >= 300) break;
    }
    setState(() => _results = out);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('البحث في القرآن')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'اكتب كلمة أو جزءًا من آية…',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _runSearch,
            ),
          ),
          if (_query.trim().length >= 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('عدد النتائج: ${toArabicDigits(_results.length)}'),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final r = _results[i];
                return ListTile(
                  title: Text(
                    r.surah.ayahs[r.ayahIndex],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: 'ScheherazadeNew', fontSize: 20),
                  ),
                  subtitle: Text(
                      'سورة ${r.surah.name} - الآية ${toArabicDigits(r.ayahIndex + 1)}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ReaderPage(surah: r.surah)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
