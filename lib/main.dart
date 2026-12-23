import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'anim.dart';
import 'appearance.dart';
import 'firebase_options.dart';
import 'models.dart' show BookingStatus;
import 'notify.dart';
import 'repository.dart';
import 'screens/permissions_screen.dart';
import 'screens/quick_book.dart';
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

// لون هادئ لكل تبويب: استكشاف، طلباتي، المحفوظات، الحساب
const tabColors = [
  Color(0xFFF5F9FD), // كريمي
  Color(0xFFF1F6FB), // سماوي
  Color(0xFFF3F7FC), // مريمية
  Color(0xFFF2F5FB), // وردي ترابي
  Color(0xFFF4F6FA), // خزامى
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
    player.play(AssetSource('ding.wav'));
    HapticFeedback.vibrate();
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
          // اسم التطبيق يمين الصفحة والإشعارات يسارها
          appBar: AppBar(
            backgroundColor: tabColors[index],
            scrolledUnderElevation: 0,
            centerTitle: false,
            title: Row(
              children: [
                Text('Booking Advisor',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        color: fg,
                        fontSize: index == 0 ? 28 : 20,
                        fontWeight: FontWeight.w900)),
                if (index != 0)
                  Expanded(
                    child: Text(
                        const ['', 'البحث', 'المفضلة', 'حجوزاتي', 'الإعدادات']
                            [index],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            toolbarHeight: 68,
            actions: [
              IconButton(
                tooltip: 'الإشعارات',
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => NotificationsScreen(repo: repo))),
                icon: Badge(
                  isLabelVisible: waiting > 0,
                  label: Text('$waiting'),
                  child: const Icon(Icons.notifications_none, size: 30),
                ),
              ),
            ],
          ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            color: tabColors[index],
            child: Material(
              type: MaterialType.transparency,
              child: WinterScene(
               hidden: index == 1,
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
          floatingActionButton: index == 0
              ? FloatingActionButton.extended(
                  onPressed: () => quickBook(context, repo),
                  backgroundColor: gold,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.bolt),
                  label: const Text('حجز سريع'),
                )
              : null,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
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
    (Icons.local_cafe, 'الرئيسية'),
    (Icons.search, 'البحث'),
    (Icons.favorite, 'المفضلة'),
    (Icons.calendar_month, 'الحجوزات'),
    (Icons.settings, 'الإعدادات'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(32),
          boxShadow: const [
            BoxShadow(
                color: Color(0x2A3A6D99), blurRadius: 20, offset: Offset(0, 6))
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
            child: Row(
              children: [
                for (final (i, item) in items.indexed)
                  Expanded(
                    child: InkResponse(
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 6),
                            decoration: BoxDecoration(
                              color: index == i
                                  ? gold.withAlpha(30)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: BounceIcon(item.$1, on: index == i),
                          ),
                          const SizedBox(height: 4),
                          Text(item.$2,
                              maxLines: 1,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: index == i ? gold : muted)),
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
