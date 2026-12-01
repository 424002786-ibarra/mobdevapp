import 'dart:async';

import 'package:flutter/material.dart';

import 'data/library.dart';
import 'screens/bookshelf_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Library.instance.initialize();
  runApp(const EbookConnectApp());
}

class EbookConnectApp extends StatelessWidget {
  const EbookConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EbookConnect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (_) => const _SplashGate(),
        '/welcome': (_) => const WelcomeScreen(),
        '/bookshelf': (_) => const BookshelfScreen(),
      },
    );
  }
}

/// Shows the splash screen briefly, then moves on to the welcome screen.
class _SplashGate extends StatefulWidget {
  const _SplashGate();

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) Navigator.of(context).pushReplacementNamed('/welcome');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SplashScreen();
}
