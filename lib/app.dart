// MaterialApp + 테마 + 플레이스홀더 홈 화면. 실제 라우팅은 Phase 3에서 확장.

import 'package:flutter/material.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/theme.dart';

class AskMeTodayApp extends StatelessWidget {
  const AskMeTodayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ask_me_today',
      theme: buildDarkTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ko'),
      home: const _BootHome(),
    );
  }
}

class _BootHome extends StatelessWidget {
  const _BootHome();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Text(
            l.appTitle,
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
      ),
    );
  }
}
