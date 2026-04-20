// Speech-to-Text 서비스 계약. 구현체는 Phase 2c에서 speech_to_text 플러그인
// 어댑터로 제공한다. 위젯·컨트롤러는 반드시 이 인터페이스 타입으로만 의존.

import 'dart:ui';

enum SttErrorKind { permissionDenied, notAvailable, timeout, networkIssue, unknown }

class SttError {
  const SttError({required this.kind, required this.message});
  final SttErrorKind kind;
  final String message;
}

abstract class SttService {
  Future<bool> initialize();
  Future<void> startListening({
    Duration listenFor,
    Duration pauseFor,
    Locale locale,
  });
  Future<void> stopListening();
  Future<void> cancel();
  Stream<String> get partialResults;
  Stream<String> get finalResults;
  Stream<SttError> get errors;
  bool get isListening;
}
