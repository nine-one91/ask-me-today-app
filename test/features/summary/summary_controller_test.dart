import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/core/meta_prefs.dart';
import 'package:ask_me_today/data/hive_boxes.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/data/repositories/retrospect_repository.dart';
import 'package:ask_me_today/features/summary/summary_controller.dart';

void main() {
  late Directory dir;
  late RetrospectRepository repo;
  late MetaPrefs prefs;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('summary_ctrl');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.retrospect)) {
      Hive.registerAdapter(RetrospectAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.turn)) {
      Hive.registerAdapter(TurnAdapter());
    }
    repo = RetrospectRepository();
    await repo.init();
    final box = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    prefs = MetaPrefs(box);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('save() persists retrospect and updates rewardLastShown', () async {
    final ctrl = SummaryController(
      repo: repo,
      prefs: prefs,
      now: () => DateTime(2026, 4, 20, 23),
    );
    final ok = await ctrl.save(Retrospect(
      id: 'x',
      createdAt: DateTime(2026, 4, 20, 23),
      durationSec: 120,
      turns: const [],
      summary: '오늘은 평온',
      keywords: const ['평온', '조용', '쉼'],
      mood: '🙂',
    ));
    expect(ok, isTrue);
    expect((await repo.getById('x'))?.summary, '오늘은 평온');
    expect(prefs.rewardLastShown?.day, 20);
  });

  testWidgets('pickRewardMessage 분기', (tester) async {
    String? day1;
    String? day2;
    String? day3;
    final ctrl = SummaryController(
      repo: repo,
      prefs: prefs,
      now: DateTime.now,
    );
    await tester.pumpWidget(Localizations(
      locale: const Locale('ko'),
      delegates: AppLocalizations.localizationsDelegates,
      child: Builder(builder: (ctx) {
        final l = AppLocalizations.of(ctx);
        day1 = ctrl.pickRewardMessage(l, consecutiveDays: 1);
        day2 = ctrl.pickRewardMessage(l, consecutiveDays: 2);
        day3 = ctrl.pickRewardMessage(l, consecutiveDays: 5);
        return const SizedBox();
      }),
    ));
    expect(day1, '잘 들었어요.');
    expect(day2, '오늘도 고마워.');
    expect(day3, '3일째 같이 있네. 고마워.');
  });
}
