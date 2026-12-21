import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'repository.dart';
import 'screens/bookings_screen.dart';
import 'screens/login_screen.dart';
import 'screens/subscribers_screen.dart';
import 'screens/venues_screen.dart';
import 'theme.dart';

void main() => runApp(const TawilatiApp());

class TawilatiApp extends StatelessWidget {
  const TawilatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'طاولتي',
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

class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  final repo = Repository();
  bool guest = false;
  int index = 0;

  @override
  void dispose() {
    repo.dispose();
    super.dispose();
  }

  void leave() {
    repo.logout();
    setState(() {
      guest = false;
      index = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        if (repo.user == null && !guest) {
          return LoginScreen(
            repo: repo,
            onGuest: () => setState(() => guest = true),
          );
        }
        final pages = [
          VenuesScreen(repo: repo, onLeave: leave),
          BookingsScreen(repo: repo, forOwner: false),
          // تبويبا المطعم والمشتركين ظاهران للجميع للتجربة فقط
          BookingsScreen(repo: repo, forOwner: true),
          SubscribersScreen(repo: repo),
        ];
        return Scaffold(
          body: SafeArea(child: pages[index]),
          bottomNavigationBar: NavigationBar(
            backgroundColor: bg2,
            indicatorColor: brand,
            selectedIndex: index,
            onDestinationSelected: (i) => setState(() => index = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.restaurant), label: 'المطاعم'),
              NavigationDestination(icon: Icon(Icons.event), label: 'حجوزاتي'),
              NavigationDestination(icon: Icon(Icons.store), label: 'للمطعم'),
              NavigationDestination(
                  icon: Icon(Icons.group), label: 'المشتركين'),
            ],
          ),
        );
      },
    );
  }
}
