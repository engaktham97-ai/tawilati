import 'dart:ui' show ImageFilter;

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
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
import 'screens/bookings_screen.dart';
import 'screens/account_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/search_screen.dart';
import 'theme.dart';
import 'winter.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!firebaseReady) {
    runApp(const MaterialApp(
        home: Scaffold(
            body: Center(child: Text('Firebase for iOS is not set up yet')))));
    return;
  }
  await Firebase.initializeApp(options: firebaseOptions);
  await loadAppearance();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark
      .copyWith(statusBarColor: Colors.transparent));
  runApp(const TawilatiApp());
}

class TawilatiApp extends StatelessWidget {
  const TawilatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ريفو',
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
  bool splashDone = false;
  int index = 0;

  @override
  void initState() {
    super.initState();
    repo.newRequests.addListener(alertOwner);
    repo.news.addListener(alertCustomer);
    repo.addListener(guard);
    repo.connect();
    repo.locate();
    repo.loadFavorites();
    repo.loadPlace();
    tabRequest.addListener(switchTab);
    onNotificationTap(() {
      wantInbox = true;
      if (mounted) setState(() {});
    });
  }

  bool wantInbox = false; // ضغط على إشعار، منفتح المركز بعد الدخول
  bool inboxOpen = false;

  Future<void> openInbox() async {
    wantInbox = false;
    if (inboxOpen || !mounted) return;
    inboxOpen = true;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => NotificationsScreen(repo: repo)));
    inboxOpen = false;
  }

  SnackBar alertBar(String text) => SnackBar(
        content: Text(text),
        action: SnackBarAction(label: 'الإشعارات', onPressed: openInbox),
      );

  bool asking = false;

  /// بعد أول تسجيل دخول: منشرح ليش، وبعدين نوافذ الإذن من النظام.
  Future<void> askOnce() async {
    if (asking) return;
    asking = true;
    try {
      final store = await SharedPreferences.getInstance();
      if (store.getBool('intro') ?? false) return;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialog) => AlertDialog(
          title: const Text('قبل ما تبلّش'),
          content: const Text(
              'منبعتلك إشعار بحالة طلبك وحجزك، ومنستعمل موقعك لنسهّل تحديد مكان التوصيل.'),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('متابعة')),
          ],
        ),
      );
      await store.setBool('intro', true);
      await askNotifications();
      await Geolocator.requestPermission();
      await repo.locate();
    } catch (_) {
    } finally {
      asking = false;
    }
  }

  bool signedIn = false;
  bool guest = false; // عم يتصفّح بدون حساب

  /// عند الخروج أو حذف الحساب: نسكّر كل الصفحات ونرجع للدخول.
  void guard() {
    final now = repo.user != null;
    if (signedIn && !now) {
      index = 0;
      guest = false;
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
    signedIn = now;
  }

  void switchTab() {
    final i = tabRequest.value;
    if (i == null) return;
    tabRequest.value = null;
    setState(() => index = i);
  }

  void alertCustomer() {
    final text = repo.news.value;
    if (text == null) return;
    showNotification('ريفو', text);
    ScaffoldMessenger.of(context).showSnackBar(alertBar(text));
  }

  final player = AudioPlayer();

  void alertOwner() {
    if (sounds.value) player.play(AssetSource('ding.wav'));
    if (haptics.value) HapticFeedback.vibrate();
    ringBell(context);
    showNotification('ريفو', 'وصلك حجز أو طلب جديد');
    ScaffoldMessenger.of(context)
        .showSnackBar(alertBar('🔔 وصلك حجز أو طلب جديد'));
  }

  @override
  void dispose() {
    tabRequest.removeListener(switchTab);
    repo.removeListener(guard);
    repo.newRequests.removeListener(alertOwner);
    repo.news.removeListener(alertCustomer);
    player.dispose();
    repo.dispose();
    super.dispose();
  }

  /// من الإعدادات: تسجيل الخروج.
  void leave() {
    // الزائر: «تسجيل الدخول» بيرجّعه لشاشة الدخول
    if (repo.user == null) {
      setState(() {
        guest = false;
        index = 0;
      });
      return;
    }
    repo.logout();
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
          return SplashScreen(onDone: () {
            setState(() => splashDone = true);
          });
        }
        // بدون حساب ما في دخول على التطبيق
        if (repo.user == null && !guest) {
          return LoginScreen(
              repo: repo,
              gate: true,
              onGuest: () => setState(() => guest = true));
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (repo.user != null) askOnce();
          if (wantInbox) openInbox();
        });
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
          extendBody: true,
          appBar: AppHeader(
            home: index == 0,
            title: const [
              '',
              'استكشاف وبحث',
              'المفضلة',
              'حجوزاتي',
              'الإعدادات'
            ][index],
            place: repo.position == null ? 'فعّل الموقع' : 'حسب موقعك',
            waiting: waiting,
            onBell: openInbox,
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
                bottom: false,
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
  // مثل شريط الآيفون: بعرض الشاشة، بدون إطار، وزجاج مضبّب يبيّن يلي تحته
  Widget build(BuildContext context) => ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: ColoredBox(
            color: bg2.withAlpha(165),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 62,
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
                                color: i == index ? gold : muted,
                                size: 23),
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
          ),
        ),
      );
}
