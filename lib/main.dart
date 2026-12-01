import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'store.dart';
import 'quran.dart';
import 'prayer.dart';
import 'hijri.dart';
import 'hifz.dart';
import 'notify.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Settings.load();
  runApp(const QuranApp());
  // Notifications are set up after the first frame so a slow or stuck
  // platform call can never block the UI on a white screen.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await NotifyService.init();
      await NotifyService.scheduleAdhan();
      await NotifyService.scheduleHifzReminder();
    } catch (_) {
      // Notifications are best-effort; the app itself must keep running.
    }
  });
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'القرآن الكريم',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B1526),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC9A227),
          brightness: Brightness.dark,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F1E38),
          centerTitle: true,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF0F1E38),
          selectedItemColor: Color(0xFFC9A227),
          unselectedItemColor: Colors.grey,
        ),
        cardColor: const Color(0xFF101E36),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  static const _titles = ['القرآن الكريم', 'مواقيت الصلاة', 'الرزنامة', 'حفظ القرآن'];

  @override
  void initState() {
    super.initState();
    _askPermissionsOnce();
  }

  Future<void> _askPermissionsOnce() async {
    final p = await SharedPreferences.getInstance();
    if (p.getBool('permAsked') != true) {
      await NotifyService.requestPermissions();
      await p.setBool('permAsked', true);
      await NotifyService.scheduleAdhan();
    }
  }

  @override
  Widget build(BuildContext context) {
    const pages = [SurahListPage(), PrayerPage(), CalendarPage(), HifzPage()];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchPage()),
            ),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.menu_book), label: 'القرآن'),
          BottomNavigationBarItem(
              icon: Icon(Icons.mosque), label: 'المواقيت'),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month), label: 'الرزنامة'),
          BottomNavigationBarItem(
              icon: Icon(Icons.school), label: 'الحفظ'),
        ],
      ),
    );
  }
}
