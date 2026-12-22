import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'repository.dart';
import 'screens/bookings_screen.dart';
import 'screens/account_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding.dart';
import 'screens/venues_screen.dart';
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
  Color(0xFFFFF9F3),
  Color(0xFFF1F7F0),
  Color(0xFFFDF1F2),
  Color(0xFFF3F2F9),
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
        if (!splashDone) {
          return SplashScreen(onDone: () => setState(() => splashDone = true));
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
          VenuesScreen(repo: repo),
          BookingsScreen(repo: repo, forOwner: false),
          FavoritesScreen(repo: repo),
          AccountScreen(repo: repo, onLeave: leave),
        ];
        return Scaffold(
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            color: tabColors[index],
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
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
            destinations: const [
              NavigationDestination(icon: Icon(Icons.search), label: 'استكشاف'),
              NavigationDestination(
                  icon: Icon(Icons.receipt_long), label: 'طلباتي'),
              NavigationDestination(
                  icon: Icon(Icons.favorite_border), label: 'المحفوظات'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline), label: 'الحساب'),
            ],
          ),
        );
      },
    );
  }
}
