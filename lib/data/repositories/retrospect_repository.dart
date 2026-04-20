// Hive의 단일 접근점. 위젯·컨트롤러는 Hive.openBox를 직접 호출하지 않는다.
// (예외: main.dart의 app_meta 마이그레이션 초기화 — 아래 migrateIfNeeded가 일원화.)

import 'dart:async';

import 'package:hive/hive.dart';

import '../../core/errors/app_error.dart';
import '../../core/result.dart';
import '../hive_boxes.dart';
import '../models/retrospect.dart';

class RetrospectRepository {
  RetrospectRepository();

  Box<Retrospect>? _box;

  Future<void> init() async {
    _box = await Hive.openBox<Retrospect>(HiveBoxes.retrospects);
  }

  Box<Retrospect> get _requireBox {
    final b = _box;
    if (b == null) {
      throw StateError('RetrospectRepository not initialized');
    }
    return b;
  }

  Future<List<Retrospect>> getAll() async {
    final list = _requireBox.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<Retrospect?> getById(String id) async {
    return _requireBox.get(id);
  }

  Future<Result<void, RepoError>> save(Retrospect r) async {
    try {
      await _requireBox.put(r.id, r);
      return const Ok(null);
    } catch (e) {
      return Err(RepoWriteFailed(e.toString()));
    }
  }

  Future<Result<void, RepoError>> delete(String id) async {
    try {
      await _requireBox.delete(id);
      return const Ok(null);
    } catch (e) {
      return Err(RepoWriteFailed(e.toString()));
    }
  }

  Future<void> clearAll() async => _requireBox.clear();

  Future<MigrationReport> migrateIfNeeded() async {
    final meta = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    final current = meta.get('schemaVersion') as int?;
    if (current == HiveBoxes.currentSchemaVersion) {
      return const MigrationReport(migrated: false);
    }
    // MVP는 스키마 v1만 존재. 향후 변경 시 여기서 분기한다.
    await meta.put('schemaVersion', HiveBoxes.currentSchemaVersion);
    return const MigrationReport(migrated: true);
  }

  Stream<List<Retrospect>> watchAll() {
    final box = _requireBox;
    late final StreamController<List<Retrospect>> controller;
    StreamSubscription<BoxEvent>? sub;

    Future<void> push() async {
      if (!controller.isClosed) controller.add(await getAll());
    }

    controller = StreamController<List<Retrospect>>(
      onListen: () {
        unawaited(push());
        sub = box.watch().listen((_) => unawaited(push()));
      },
      onCancel: () async {
        await sub?.cancel();
        sub = null;
      },
    );
    return controller.stream;
  }
}

class MigrationReport {
  const MigrationReport({required this.migrated, this.backupBoxName});
  final bool migrated;
  final String? backupBoxName;
}
