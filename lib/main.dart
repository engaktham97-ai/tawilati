import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'anim.dart';
import 'appearance.dart';
import 'ui.dart';
import 'firebase_options.dart';
import 'models.dart' show BookingStatus;
import 'notify.dart';
import 'repository.dart';
import 'screens/permissions_screen.dart';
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
import 'winter.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  await loadAppearance();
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
      // الوضع الداكن يشمل كل الصفحات
      builder: (context, child) => DarkFilter(child: child!),
      home: const Root(),
    );
  }
}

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
  bool askPermissions = false;
  bool areaDone = false;
  int index = 0;

  @override
  void initState() {
    super.initState();
    repo.newRequests.addListener(alertOwner);
    repo.news.addListener(alertCustomer);
    repo.connect();
    repo.locate();
    repo.loadFavorites();
    checkPermissions();
  }

  Future<void> checkPermissions() async {
    try {
      final store = await SharedPreferences.getInstance();
      if (!(store.getBool('permissions') ?? false) && mounted) {
        setState(() => askPermissions = true);
      }
    } catch (_) {}
  }

  Future<void> permissionsDone() async {
    setState(() => askPermissions = false);
    repo.locate();
    try {
      final store = await SharedPreferences.getInstance();
      await store.setBool('permissions', true);
    } catch (_) {}
  }

  void alertCustomer() {
    final text = repo.news.value;
    if (text == null) return;
    showNotification('Booking Advisor', text);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  final player = AudioPlayer();

  void alertOwner() {
    if (sounds.value) player.play(AssetSource('ding.wav'));
    if (haptics.value) HapticFeedback.vibrate();
    ringBell(context);
    showNotification('Booking Advisor', 'وصلك حجز أو طلب جديد');
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🔔 وصلك حجز أو طلب جديد')));
  }

  @override
  void dispose() {
    repo.newRequests.removeListener(alertOwner);
    repo.news.removeListener(alertCustomer);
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
        if (askPermissions) {
          return PermissionsScreen(onDone: permissionsDone);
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
          FavoritesScreen(
              repo: repo, onExplore: () => setState(() => index = 0)),
          BookingsScreen(
              repo: repo,
              forOwner: false,
              onExplore: () => setState(() => index = 0)),
          AccountScreen(
              repo: repo,
              onLeave: leave,
              onUser: () => setState(() => index = 0)),
        ];
        final waiting = repo.manages
            ? repo.managedRequests
                .where((r) => r.status == BookingStatus.pending)
                .length
            : 0;
        return Scaffold(
          appBar: AppHeader(
            home: index == 0,
            title: const [
              '',
              'استكشاف وبحث',
              'المفضلة',
              'حجوزاتي',
              'الإعدادات'
            ][index],
            place: repo.homeArea == null
                ? 'درعا، الحراك'
                : 'درعا، ${repo.homeArea}',
            waiting: waiting,
            onBell: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => NotificationsScreen(repo: repo))),
            onAvatar: () => setState(() => index = 4),
            onSearch: () => setState(() => index = 1),
            onBack: () => setState(() => index = 0),
          ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            color: bg,
            child: Material(
              type: MaterialType.transparency,
              child: WinterScene(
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
          ),
          bottomNavigationBar: BottomBar(
            index: index,
            onTap: (i) => setState(() => index = i),
          ),
        );
  }
}

class BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const BottomBar({super.key, required this.index, required this.onTap});

  static const items = [
    (Icons.home_outlined, Icons.home, 'الرئيسية'),
    (Icons.search, Icons.search, 'البحث'),
    (Icons.favorite_border, Icons.favorite, 'المفضلة'),
    (Icons.confirmation_number_outlined, Icons.confirmation_number, 'الحجوزات'),
    (Icons.settings_outlined, Icons.settings, 'الإعدادات'),
  ];

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: bg,
        child: SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xF2222733),
              borderRadius: BorderRadius.circular(34),
              border: Border.all(color: gold.withAlpha(70)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 20,
                    offset: Offset(0, 6))
              ],
            ),
            child: Row(
              children: [
                for (final (i, item) in items.indexed)
                  Expanded(
                    child: InkResponse(
                      onTap: () {
                        if (haptics.value) HapticFeedback.selectionClick();
                        onTap(i);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedScale(
                            scale: i == index ? 1.15 : 1,
                            duration: const Duration(milliseconds: 250),
                            child: Icon(i == index ? item.$2 : item.$1,
                                color: i == index ? gold : muted),
                          ),
                          const SizedBox(height: 2),
                          Text(item.$3,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: i == index ? gold : muted)),
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(top: 2),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == index ? gold : Colors.transparent),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}
