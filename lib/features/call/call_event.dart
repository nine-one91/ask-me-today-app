// CallController에 들어오는 모든 이벤트. ARCHITECTURE §7.2 전이표 1열(이벤트)과 1:1.

import '../../core/errors/app_error.dart';
import '../../services/stt_service.dart';
import '../../services/tts_service.dart';

sealed class CallEvent {
  const CallEvent();
}

// --- 사용자 입력 ---
final class StartCall extends CallEvent {
  const StartCall();
}
final class UserEnd extends CallEvent {
  const UserEnd();
}
final class UserCancelStarting extends CallEvent {
  const UserCancelStarting();
}
final class UserContinue extends CallEvent {
  const UserContinue();
}
final class UserConfirmEnd extends CallEvent {
  const UserConfirmEnd();
}
final class UserDiscard extends CallEvent {
  const UserDiscard();
}

// --- 내부 타이머 ---
final class CountdownTick extends CallEvent {
  const CountdownTick();
}

// --- STT/TTS/Audio 콜백 ---
final class TtsComplete extends CallEvent {
  const TtsComplete();
}
final class TtsErrored extends CallEvent {
  const TtsErrored(this.event);
  final TtsEvent event;
}
final class SttPartial extends CallEvent {
  const SttPartial(this.text);
  final String text;
}
final class SttFinal extends CallEvent {
  const SttFinal(this.text);
  final String text;
}
final class SttEmpty extends CallEvent {
  const SttEmpty();
}
final class SttErrored extends CallEvent {
  const SttErrored(this.error);
  final SttError error;
}

// --- LLM 결과 ---
final class LlmOk extends CallEvent {
  const LlmOk(this.content);
  final String content;
}
final class LlmFailed extends CallEvent {
  const LlmFailed(this.error);
  final LlmError error;
}
final class SummaryOk extends CallEvent {
  const SummaryOk(this.summary, this.keywords, this.mood);
  final String summary;
  final List<String> keywords;
  final String mood;
}
final class SummaryFail extends CallEvent {
  const SummaryFail(this.error);
  final LlmError error;
}
final class TurnsTooFew extends CallEvent {
  const TurnsTooFew();
}

// --- 인터럽션/백그라운드/위기 ---
final class InterruptionBegan extends CallEvent {
  const InterruptionBegan();
}
final class InterruptionEnded extends CallEvent {
  const InterruptionEnded();
}
final class Backgrounded extends CallEvent {
  const Backgrounded();
}
final class Foregrounded extends CallEvent {
  const Foregrounded();
}
final class CrisisDetected extends CallEvent {
  const CrisisDetected();
}
final class NetOffline extends CallEvent {
  const NetOffline();
}

// --- 침묵 타이머 ---
enum SilenceKind { soften1, soften2, endProposal }

final class SilenceReached extends CallEvent {
  const SilenceReached(this.decision);
  final SilenceKind decision;
}
