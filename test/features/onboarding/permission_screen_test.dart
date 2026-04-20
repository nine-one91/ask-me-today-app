import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/di.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/features/onboarding/permission_screen.dart';
import 'package:ask_me_today/services/permission_service.dart';

class _FakePermissionService implements PermissionService {
  PermissionStatus next = PermissionStatus.granted;
  int requestCount = 0;
  @override
  Future<PermissionStatus> status(AppPermission p) async =>
      PermissionStatus.denied;
  @override
  Future<PermissionStatus> request(AppPermission p) async {
    requestCount++;
    return next;
  }
  @override
  Future<bool> openAppSettings() async => true;
}

void main() {
  testWidgets('Allow 버튼은 두 권한을 순차 요청한다', (tester) async {
    final fake = _FakePermissionService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [permissionServiceProvider.overrideWithValue(fake)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ko'),
          // Stub route handler so pushReplacementNamed doesn't throw
          onGenerateRoute: (_) =>
              MaterialPageRoute(builder: (_) => const SizedBox.shrink()),
          home: const PermissionScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('허용하기'));
    await tester.pump();

    expect(fake.requestCount, 2);
  });
}
