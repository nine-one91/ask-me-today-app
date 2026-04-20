// 통화 상태 sealed 계층. ARCHITECTURE §7.1 정의.
// - 모든 상태는 공통 메타(elapsed, history, silenceAccumMs, crisisMode)를 가진다.
// - CallController는 이 타입의 값을 교체하는 방식으로만 상태를 변경한다.

import '../../core/errors/app_error.dart';
import '../../data/models/message.dart';
import '../../data/models/retrospect.dart';

enum PauseReason { interruption, backgrounded, crisis }

sealed class CallState {
  const CallState({
    this.elapsed = Duration.zero,
    this.history = const <Message>[],
    this.silenceAccumMs = 0,
    this.crisisMode = false,
    this.soften1Used = false,
    this.soften2Used = false,
  });

  final Duration elapsed;
  final List<Message> history;
  final int silenceAccumMs;
  final bool crisisMode;
  final bool soften1Used;
  final bool soften2Used;
}

final class Idle extends CallState {
  const Idle();
}

final class Starting extends CallState {
  const Starting({required this.countdown, super.history});
  final int countdown;
}

final class AiSpeaking extends CallState {
  const AiSpeaking({
    required this.text,
    super.elapsed,
    super.history,
    super.silenceAccumMs,
    super.crisisMode,
    super.soften1Used,
    super.soften2Used,
  });
  final String text;
}

final class Listening extends CallState {
  const Listening({
    required this.firstTurn,
    super.elapsed,
    super.history,
    super.silenceAccumMs,
    super.crisisMode,
    super.soften1Used,
    super.soften2Used,
  });
  final bool firstTurn;
}

final class Transcribing extends CallState {
  const Transcribing({
    required this.partial,
    super.elapsed,
    super.history,
    super.silenceAccumMs,
    super.crisisMode,
    super.soften1Used,
    super.soften2Used,
  });
  final String partial;
}

final class Thinking extends CallState {
  const Thinking({
    required this.retryCount,
    super.elapsed,
    super.history,
    super.silenceAccumMs,
    super.crisisMode,
    super.soften1Used,
    super.soften2Used,
  });
  final int retryCount;
}

final class Paused extends CallState {
  const Paused({
    required this.before,
    required this.reason,
    this.pausedAt,
    super.elapsed,
    super.history,
    super.silenceAccumMs,
    super.crisisMode,
    super.soften1Used,
    super.soften2Used,
  });
  final CallState before;
  final PauseReason reason;
  final DateTime? pausedAt;
}

final class ConfirmingEnd extends CallState {
  const ConfirmingEnd({
    required this.before,
    super.elapsed,
    super.history,
    super.silenceAccumMs,
    super.crisisMode,
    super.soften1Used,
    super.soften2Used,
  });
  final CallState before;
}

final class Summarizing extends CallState {
  const Summarizing({super.elapsed, super.history, super.crisisMode});
}

final class Done extends CallState {
  const Done({this.draft, super.history});
  final Retrospect? draft;
}

final class Fatal extends CallState {
  const Fatal({required this.error, super.history});
  final AppError error;
}
