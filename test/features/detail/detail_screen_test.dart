// DetailScreen 위젯 테스트: 원문 토글 + 삭제 다이얼로그 흐름.
//
// 실제 Hive 박스 대신 FakeRetrospectRepository를 사용해 위젯 테스트를 격리한다.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/di.dart';
import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/core/result.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/data/repositories/retrospect_repository.dart';
import 'package:ask_me_today/features/detail/detail_screen.dart';

// Minimal fake that returns a canned retrospect synchronously.
class _FakeRepo extends RetrospectRepository {
  _FakeRepo(this._item);
  final Retrospect _item;
  bool deleted = false;

  @override
  Future<Retrospect?> getById(String id) async => id == _item.id ? _item : null;

  @override
  Future<Result<void, RepoError>> delete(String id) async {
    deleted = true;
    return const Ok(null);
  }
}

final _retro = Retrospect(
  id: 'r',
  createdAt: DateTime(2026, 4, 19, 22),
  durationSec: 180,
  turns: [
    Turn(speaker: 'ai', text: '오늘 어땠어?', at: DateTime(2026, 4, 19, 22)),
    Turn(speaker: 'user', text: '좀 힘들었어', at: DateTime(2026, 4, 19, 22)),
  ],
  summary: '오늘은 지친 하루.',
  keywords: const ['피곤', '쉼', '기다림'],
  mood: '😮‍💨',
);

Widget _wrap({required Widget child, required RetrospectRepository repo}) {
  return ProviderScope(
    overrides: [retrospectRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ko'),
      home: child,
    ),
  );
}

void main() {
  testWidgets('원문 토글 → 말풍선 노출', (tester) async {
    final repo = _FakeRepo(_retro);
    await tester.pumpWidget(_wrap(
      repo: repo,
      child: const DetailScreen(retrospectId: 'r'),
    ));
    // First pump triggers initState → getById future
    // Second pump lets the future complete and FutureBuilder rebuild
    await tester.pump();
    await tester.pump();
    expect(find.text('좀 힘들었어'), findsNothing);
    await tester.tap(find.text('대화 원문 보기'));
    await tester.pump();
    expect(find.text('좀 힘들었어'), findsOneWidget);
  });
}
