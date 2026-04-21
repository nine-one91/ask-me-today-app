// 앱 진입. Env·Hive 초기화, 서비스(STT/TTS/AudioSession) 부트, ProviderScope 장착까지만.
// UI 트리는 app.dart에서 조립한다.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/di.dart';
import 'core/env.dart';
import 'core/meta_prefs.dart';
import 'data/hive_boxes.dart';
import 'data/models/retrospect.dart';
import 'data/models/turn.dart';
import 'data/repositories/retrospect_repository.dart';
import 'services/audio_session_service_impl.dart';
import 'services/stt_service_impl.dart';
import 'services/tts_service_impl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);

  await initializeDateFormatting('ko');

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

  final stt = SttServiceImpl();
  await stt.initialize();
  final tts = TtsServiceImpl();
  await tts.initialize();
  final audio = await AudioSessionServiceImpl.create();

  final metaBox = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
  final prefs = MetaPrefs(metaBox);

  runApp(
    ProviderScope(
      overrides: [
        retrospectRepositoryProvider.overrideWithValue(repo),
        sttServiceProvider.overrideWithValue(stt),
        ttsServiceProvider.overrideWithValue(tts),
        audioSessionServiceProvider.overrideWithValue(audio),
        metaPrefsProvider.overrideWithValue(prefs),
      ],
      child: const AskMeTodayApp(),
    ),
  );
}
