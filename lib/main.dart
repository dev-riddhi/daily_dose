import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/intro_screen.dart';
import 'services/preferences_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Daily News',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: const _Bootstrapper(),
    );
  }
}

class _Bootstrapper extends StatelessWidget {
  const _Bootstrapper();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootData>(
      future: _load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data;
        final onboarded = data?.onboarded ?? false;
        final categories = data?.categories ?? const <String>[];

        if (!onboarded) {
          return const IntroScreen();
        }

        return HomeScreen(preferredCategories: categories);
      },
    );
  }

  Future<_BootData> _load() async {
    final prefs = PreferencesService();
    final onboarded = await prefs.isOnboardingComplete();
    final categories = await prefs.getPreferredCategories();
    return _BootData(onboarded: onboarded, categories: categories);
  }
}

class _BootData {
  const _BootData({required this.onboarded, required this.categories});

  final bool onboarded;
  final List<String> categories;
}
