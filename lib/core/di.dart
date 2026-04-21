// Phase 0+1+2c 시점 Provider 모음.
// STT/TTS/AudioSession은 비동기 initialize가 필요하므로 main()에서 override한다.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/models/retrospect.dart';
import '../data/repositories/retrospect_repository.dart';
import '../features/call/call_controller.dart';
import '../features/call/call_state.dart';
import '../features/call/llm_port.dart';
import '../services/audio_session_service.dart';
import '../services/connectivity_service.dart';
import '../services/connectivity_service_impl.dart';
import '../services/llm_service.dart';
import '../services/permission_service.dart';
import '../services/permission_service_impl.dart';
import '../services/stt_service.dart';
import '../services/tts_service.dart';
import '../services/wakelock_controller.dart';
import '../services/wakelock_controller_impl.dart';
import 'env.dart';
import 'logger.dart';
import 'meta_prefs.dart';

final loggerProvider = Provider<AppLogger>((ref) {
  return AppLogger(level: Env.isDev ? LogLevel.debug : LogLevel.warning);
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final llmServiceProvider = Provider<LlmService>((ref) {
  return LlmService(
    client: ref.watch(httpClientProvider),
    apiKey: Env.openAiKey,
    model: Env.openAiModel,
  );
});

final llmPortProvider = Provider<LlmPort>((ref) {
  return LlmServiceAdapter(ref.watch(llmServiceProvider));
});

final retrospectRepositoryProvider = Provider<RetrospectRepository>((ref) {
  throw UnimplementedError('override with initialized repo in main()');
});

final retrospectsProvider = StreamProvider<List<Retrospect>>((ref) {
  return ref.watch(retrospectRepositoryProvider).watchAll();
});

final sttServiceProvider = Provider<SttService>((_) {
  throw UnimplementedError('override in main()');
});

final ttsServiceProvider = Provider<TtsService>((_) {
  throw UnimplementedError('override in main()');
});

final audioSessionServiceProvider = Provider<AudioSessionService>((_) {
  throw UnimplementedError('override in main()');
});

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityServiceImpl();
});

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionServiceImpl();
});

final wakelockControllerProvider = Provider<WakelockController>((ref) {
  return WakelockPlusController();
});

final metaPrefsProvider = Provider<MetaPrefs>((_) {
  throw UnimplementedError('override in main()');
});

final onlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).isOnline;
});

final callControllerProvider =
    StateNotifierProvider.autoDispose<CallController, CallState>((ref) {
  final prefs = ref.watch(metaPrefsProvider);
  return CallController(
    stt: ref.watch(sttServiceProvider),
    tts: ref.watch(ttsServiceProvider),
    audio: ref.watch(audioSessionServiceProvider),
    llm: ref.watch(llmPortProvider),
    wakelock: ref.watch(wakelockControllerProvider),
    now: DateTime.now,
    lastOpener: prefs.lastOpener,
    gapSinceLast: null,
  );
});
