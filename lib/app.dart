import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'state/finance_store.dart';
import 'ui/home_shell.dart';
import 'ui/onboarding/onboarding_screen.dart';
import 'ui/splash/splash_screen.dart';

class GestFinancApp extends StatelessWidget {
  const GestFinancApp({super.key, this.showSplash = true});

  /// Abertura animada com o logotipo (desligada nos testes).
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    const seed = Color(0xFF00796B);
    return MaterialApp(
      title: 'Kumbu',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'PT'),
      supportedLocales: const [Locale('pt', 'PT'), Locale('pt', 'BR'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: switch (store.settings.themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      theme: ThemeData(colorSchemeSeed: seed, useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark, useMaterial3: true),
      home: SplashGate(
        enabled: showSplash,
        child: !store.loaded
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : store.settings.onboarded
                ? const HomeShell()
                : const OnboardingScreen(),
      ),
    );
  }
}
