import 'dart:io';

import 'package:ask_me_today/data/hive_boxes.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/data/repositories/retrospect_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tmp;
  late RetrospectRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('amt_repo_');
    Hive.init(tmp.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.retrospect)) {
      Hive.registerAdapter(RetrospectAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.turn)) {
      Hive.registerAdapter(TurnAdapter());
    }
    repo = RetrospectRepository();
    await repo.init();
  });

  tearDown(() async {
    await Hive.close();
    await tmp.delete(recursive: true);
  });

  Retrospect mk(String id, DateTime at) => Retrospect(
        id: id,
        createdAt: at,
        durationSec: 90,
        turns: [
          Turn(speaker: 'ai', text: '오늘 어땠어?', at: at),
          Turn(
            speaker: 'user',
            text: '그냥 평범했어',
            at: at.add(const Duration(seconds: 5)),
          ),
        ],
        summary: '평범한 하루',
        keywords: const ['하루', '평범', '기록'],
        mood: '😌',
      );

  test('save & getById', () async {
    final r = mk('a', DateTime(2026, 4, 20, 21, 45));
    await repo.save(r);
    final loaded = await repo.getById('a');
    expect(loaded, isNotNull);
    expect(loaded!.summary, '평범한 하루');
    expect(loaded.turns.length, 2);
  });

  test('getAll은 createdAt desc 정렬', () async {
    final older = mk('o', DateTime(2026, 4, 19));
    final newer = mk('n', DateTime(2026, 4, 20));
    await repo.save(older);
    await repo.save(newer);
    final all = await repo.getAll();
    expect(all.map((e) => e.id).toList(), ['n', 'o']);
  });

  test('delete', () async {
    final r = mk('x', DateTime.now());
    await repo.save(r);
    await repo.delete('x');
    expect(await repo.getById('x'), isNull);
  });

  test('watchAll은 save 시 새 스냅샷 내보낸다', () async {
    final stream = repo.watchAll();
    final events = <List<Retrospect>>[];
    final sub = stream.listen(events.add);

    await repo.save(mk('a', DateTime(2026, 4, 20)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await repo.save(mk('b', DateTime(2026, 4, 20, 0, 0, 1)));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(events.length, greaterThanOrEqualTo(2));
    expect(events.last.map((e) => e.id).toSet(), {'a', 'b'});
    await sub.cancel();
  });

  group('migration', () {
    test('app_meta에 schemaVersion 없으면 현재 버전으로 기록', () async {
      final meta = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
      expect(meta.get('schemaVersion'), isNull);

      final report = await repo.migrateIfNeeded();

      expect(report.migrated, true);
      expect(meta.get('schemaVersion'), HiveBoxes.currentSchemaVersion);
    });

    test('이미 현재 버전이면 no-op', () async {
      final meta = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
      await meta.put('schemaVersion', HiveBoxes.currentSchemaVersion);

      final report = await repo.migrateIfNeeded();
      expect(report.migrated, false);
    });
  });
}
