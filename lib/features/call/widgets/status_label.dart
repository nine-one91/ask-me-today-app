// CallState → 표시 문구 매핑 단일 진입점. UI_GUIDE §14.3 표 구현.

import 'package:flutter/widgets.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../call_state.dart';
import '../timings.dart';

String statusLabelFor(BuildContext context, CallState state) {
  final l = AppLocalizations.of(context);
  return switch (state) {
    Idle() => '',
    Starting() => l.callStatusStarting,
    AiSpeaking() => l.callStatusAiSpeaking,
    Listening(:final firstTurn, :final silenceAccumMs) => () {
        if (silenceAccumMs >= 8000) return l.callStatusListening8s;
        if (silenceAccumMs >= 4000) return l.callStatusListening4s;
        return firstTurn ? l.callStatusListeningFirst : l.callStatusListening;
      }(),
    Transcribing() => l.callStatusListening,
    Thinking(:final retryCount) =>
      retryCount > 0 ? l.callStatusThinkingLong : l.callStatusThinking,
    Paused(:final reason) => switch (reason) {
        PauseReason.interruption => l.callStatusPausedInterruption,
        PauseReason.backgrounded => l.callStatusPausedBackground,
        PauseReason.crisis => l.callStatusPausedCrisis,
      },
    ConfirmingEnd() => '',
    Summarizing(:final elapsed) =>
      elapsed >= closingModeAt ? l.callStatusClosing : l.callStatusSummarizing,
    Done() => '',
    Fatal() => '',
  };
}
