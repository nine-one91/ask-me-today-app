// smoke_test.dart
//
// 앱이 기동되고 홈 화면(또는 권한 화면)이 렌더되는지 확인하는 최소 연기 테스트.

import 'package:ask_me_today/app.dart';
import 'package:ask_me_today/core/di.dart';
import 'package:ask_me_today/core/meta_prefs.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/services/permission_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late MetaPrefs prefs;

  setUpAll(() async {
    prefs = await openSeenMetaPrefs(boxSuffix: '_smoke');
  });

  testWidgets('boots and renders home or permission screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metaPrefsProvider.overrideWithValue(prefs),
          retrospectsProvider.overrideWith(
            (_) => Stream<List<Retrospect>>.value(const []),
          ),
          onlineProvider.overrideWith((_) => Stream<bool>.value(true)),
        ],
        child: const AskMeTodayApp(),
      ),
    );
    await tester.pump();
    await tester.pump();
    // In test environment permissions are not granted, so PermissionScreen shows.
    // Alternatively HomeScreen may show — either way Scaffold renders.
    expect(find.byType(Scaffold), findsWidgets);
  });
}
