// lib/app.dart
//
// MaterialApp + 테마 + 라우팅 + 부팅 분기(권한 미허용 시 PermissionScreen).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/di.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/permission_screen.dart';
import 'services/permission_service.dart';

class AskMeTodayApp extends ConsumerWidget {
  const AskMeTodayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ask_me_today',
      theme: buildDarkTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ko'),
      onGenerateRoute: onGenerateRoute,
      home: const _AppRoot(),
    );
  }
}

class _AppRoot extends ConsumerStatefulWidget {
  const _AppRoot();
  @override
  ConsumerState<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends ConsumerState<_AppRoot> {
  late Future<bool> _permissionsOk;

  @override
  void initState() {
    super.initState();
    _permissionsOk = _checkPermissions();
  }

  Future<bool> _checkPermissions() async {
    final svc = ref.read(permissionServiceProvider);
    final mic = await svc.status(AppPermission.microphone);
    final speech = await svc.status(AppPermission.speechRecognition);
    return mic == PermissionStatus.granted &&
        speech == PermissionStatus.granted;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _permissionsOk,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(body: SizedBox.shrink());
        }
        return snap.data == true ? const HomeScreen() : const PermissionScreen();
      },
    );
  }
}
