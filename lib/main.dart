import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'anim.dart';
import 'firebase_options.dart';
import 'models.dart' show BookingStatus;
import 'repository.dart';
import 'screens/bookings_screen.dart';
import 'screens/account_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding.dart';
import 'screens/brand_splash.dart';
import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/search_screen.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  runApp(const TawilatiApp());
}

class TawilatiApp extends StatelessWidget {
  const TawilatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Booking Advisor',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Root(),
    );
  }
}

// لون هادئ لكل تبويب: استكشاف، طلباتي، المحفوظات، الحساب
const tabColors = [
  Color(0xFFFAF6F0), // كريمي
  Color(0xFFEFF3F6), // سماوي
  Color(0xFFF0F4EC), // مريمية
  Color(0xFFF8EFEC), // وردي ترابي
  Color(0xFFF0F0F5), // خزامى
];

class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  final repo = Repository();
  bool guest = false;
  bool welcomed = false;
  bool splashDone = false;
  bool brandDone = false;
  bool areaDone = false;
  int index = 0;

  @override
  void initState() {
    super.initState();
    repo.newRequests.addListener(alertOwner);
    repo.connect();
  }

  final player = AudioPlayer();

  void alertOwner() {
    player.play(AssetSource('ding.wav'));
    HapticFeedback.vibrate();
    ringBell(context);
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🔔 وصلك حجز أو طلب جديد')));
  }

  @override
  void dispose() {
    repo.newRequests.removeListener(alertOwner);
    player.dispose();
    repo.dispose();
    super.dispose();
  }

  void leave() {
    repo.logout();
    setState(() {
      guest = false;
      areaDone = false;
      index = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        // تأثير ناعم عند الانتقال بين مراحل البداية
        final page = stage();
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
        );
      },
    );
  }

  Widget stage() {
        if (!splashDone) {
          return SplashScreen(onDone: () => setState(() => splashDone = true));
        }
        if (!brandDone) {
          return BrandSplash(onDone: () => setState(() => brandDone = true));
        }
        if (!welcomed && repo.user == null) {
          return WelcomeScreen(
              onStart: () => setState(() => welcomed = true));
        }
        if (repo.user == null && !guest) {
          return LoginScreen(
            repo: repo,
            onGuest: () => setState(() => guest = true),
          );
        }
        if (!areaDone) {
          // اختيار المنطقة مرة كل تشغيل
          return AreaScreen(
            repo: repo,
            onDone: () => setState(() => areaDone = true),
          );
        }
        final pages = [
          HomeScreen(repo: repo),
          SearchScreen(repo: repo),
          FavoritesScreen(repo: repo),
          BookingsScreen(repo: repo, forOwner: false),
          AccountScreen(repo: repo, onLeave: leave),
        ];
        final waiting = repo.manages
            ? repo.managedRequests
                .where((r) => r.status == BookingStatus.pending)
                .length
            : 0;
        return Scaffold(
          // اسم التطبيق يمين الصفحة والإشعارات يسارها
          appBar: AppBar(
            backgroundColor: tabColors[index],
            scrolledUnderElevation: 0,
            centerTitle: false,
            title: const Text('Booking Advisor',
                textDirection: TextDirection.ltr,
                style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
            actions: [
              IconButton(
                tooltip: 'الإشعارات',
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => NotificationsScreen(repo: repo))),
                icon: Badge(
                  isLabelVisible: waiting > 0,
                  label: Text('$waiting'),
                  child: const Icon(Icons.notifications_none),
                ),
              ),
            ],
          ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            color: tabColors[index],
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                              begin: const Offset(0.08, 0), end: Offset.zero)
                          .animate(animation),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                      key: ValueKey(index), child: pages[index]),
                ),
              ),
            ),
          ),
          bottomNavigationBar: NavigationBar(
            backgroundColor: bg2,
            indicatorColor: brand,
            selectedIndex: index,
            onDestinationSelected: (i) => setState(() => index = i),
            destinations: [
              for (final (i, d) in const [
                (Icons.home, 'الرئيسية'),
                (Icons.search, 'البحث'),
                (Icons.favorite, 'المفضلة'),
                (Icons.receipt_long, 'الحجوزات'),
                (Icons.settings, 'الإعدادات'),
              ].indexed)
                NavigationDestination(
                    icon: BounceIcon(d.$1, on: index == i), label: d.$2),
            ],
          ),
        );
  }
}
