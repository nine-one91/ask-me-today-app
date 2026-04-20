// 앱 진입. Env·Hive 초기화, Repository 부트, ProviderScope 장착까지만 수행한다.
// UI 트리는 app.dart에서 조립한다.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/di.dart';
import 'core/env.dart';
import 'data/hive_boxes.dart';
import 'data/models/retrospect.dart';
import 'data/models/turn.dart';
import 'data/repositories/retrospect_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);

  try {
    await Env.load();
  } catch (_) {
    // .env 미비: dart-define fallback만 사용.
  }

  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(HiveTypeIds.retrospect)) {
    Hive.registerAdapter(RetrospectAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.turn)) {
    Hive.registerAdapter(TurnAdapter());
  }

  final repo = RetrospectRepository();
  await repo.init();
  await repo.migrateIfNeeded();

  runApp(
    ProviderScope(
      overrides: [
        retrospectRepositoryProvider.overrideWithValue(repo),
      ],
      child: const AskMeTodayApp(),
    ),
  );
}
