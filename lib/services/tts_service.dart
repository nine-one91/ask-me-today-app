// Text-to-Speech 서비스 계약. Phase 2c에서 flutter_tts 어댑터로 구현.
// speak()는 이전 발화를 내부적으로 cancel하고 새로 시작한다.

enum TtsEventKind { start, complete, cancel, error }

class TtsEvent {
  const TtsEvent({required this.kind, this.message});
  final TtsEventKind kind;
  final String? message;
}

abstract class TtsService {
  Future<bool> initialize({String language = 'ko-KR'});
  Future<void> speak(String text);
  Future<void> stop();
  Future<List<String>> availableVoices();
  Stream<TtsEvent> get events;
  bool get isSpeaking;
}
