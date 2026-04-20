// Phase 0+1 시점에 필요한 Provider만 모은다.
// 상태 머신·서비스 래퍼(STT/TTS/AudioSession/Connectivity/Permission)는 Phase 2에서 추가.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/models/retrospect.dart';
import '../data/repositories/retrospect_repository.dart';
import '../services/llm_service.dart';
import 'env.dart';
import 'logger.dart';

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

final retrospectRepositoryProvider = Provider<RetrospectRepository>((ref) {
  throw UnimplementedError('override with initialized repo in main()');
});

final retrospectsProvider = StreamProvider<List<Retrospect>>((ref) {
  return ref.watch(retrospectRepositoryProvider).watchAll();
});
