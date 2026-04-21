import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/di.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/features/home/home_screen.dart';
import 'package:ask_me_today/services/connectivity_service.dart';

class _FakeConnectivity implements ConnectivityService {
  _FakeConnectivity({required this.online});
  final bool online;
  @override
  Stream<bool> get isOnline => Stream<bool>.value(online);
  @override
  Future<bool> currentlyOnline() async => online;
}

Widget _wrap({required Widget child, required List<Override> overrides}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ko'),
      onGenerateRoute: (_) =>
          MaterialPageRoute(builder: (_) => const SizedBox.shrink()),
      home: child,
    ),
  );
}

void main() {
  testWidgets('빈 상태 — 일러스트 카피와 CTA 노출', (tester) async {
    await tester.pumpWidget(_wrap(
      child: const HomeScreen(),
      overrides: [
        retrospectsProvider.overrideWith(
          (_) => Stream<List<Retrospect>>.value(const []),
        ),
        onlineProvider.overrideWith(
          (_) => Stream<bool>.value(true),
        ),
        connectivityServiceProvider
            .overrideWithValue(_FakeConnectivity(online: true)),
      ],
    ));
    await tester.pump();
    await tester.pump();
    expect(find.text('아직 회고가 없어요'), findsOneWidget);
    expect(find.text('오늘 통화하기'), findsOneWidget);
  });

  testWidgets('리스트 — 회고 1건 노출', (tester) async {
    final item = Retrospect(
      id: 'r1',
      createdAt: DateTime(2026, 4, 19, 22),
      durationSec: 180,
      turns: [Turn(speaker: 'user', text: '오늘 좀 힘들었어', at: DateTime(2026, 4, 19, 22))],
      summary: '오늘은 일이 많아 지쳤다.',
      keywords: ['피곤', '야근', '한숨'],
      mood: '😮‍💨',
    );
    await tester.pumpWidget(_wrap(
      child: const HomeScreen(),
      overrides: [
        retrospectsProvider.overrideWith((_) => Stream<List<Retrospect>>.value([item])),
        onlineProvider.overrideWith((_) => Stream<bool>.value(true)),
        connectivityServiceProvider
            .overrideWithValue(_FakeConnectivity(online: true)),
      ],
    ));
    await tester.pump();
    await tester.pump();
    expect(find.text('오늘은 일이 많아 지쳤다.'), findsOneWidget);
    expect(find.text('#피곤'), findsOneWidget);
  });

  testWidgets('오프라인 — 배너 노출 + CTA 비활성', (tester) async {
    await tester.pumpWidget(_wrap(
      child: const HomeScreen(),
      overrides: [
        retrospectsProvider.overrideWith(
          (_) => Stream<List<Retrospect>>.value(const []),
        ),
        onlineProvider.overrideWith(
          (_) => Stream<bool>.value(false),
        ),
        connectivityServiceProvider
            .overrideWithValue(_FakeConnectivity(online: false)),
      ],
    ));
    await tester.pump();
    await tester.pump();
    expect(find.text('오프라인이야. 연결되면 다시 시작할 수 있어.'), findsOneWidget);
    final cta = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(cta.onPressed, isNull);
  });
}
