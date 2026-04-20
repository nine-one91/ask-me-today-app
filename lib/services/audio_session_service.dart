// iOS AVAudioSession / Android AudioFocus 추상화. TTS/STT 전환 시 카테고리 재구성
// 책임과 인터럽션(전화·알람·BT 연결) 이벤트 스트림을 제공한다.

enum InterruptionKind { began, ended }

class InterruptionEvent {
  const InterruptionEvent({required this.kind, required this.shouldResume});
  final InterruptionKind kind;
  final bool shouldResume;
}

abstract class AudioSessionService {
  Future<void> configureForTts();
  Future<void> configureForStt();
  Stream<InterruptionEvent> get interruptions;
}
