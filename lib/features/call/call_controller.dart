// 통화 상태 머신. ARCHITECTURE §7.2 전이표를 이 파일 한 곳에서만 구현한다.
// 위젯은 StateNotifier 구독으로 상태를 렌더하고 handle(event)로 전이시킨다.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/app_error.dart';
import '../../core/result.dart';
import '../../data/models/message.dart';
import '../../data/models/retrospect.dart';
import '../../data/models/turn.dart';
import '../../services/audio_session_service.dart';
import '../../services/stt_service.dart';
import '../../services/tts_service.dart';
import '../../services/wakelock_controller.dart';
import 'call_event.dart';
import 'call_state.dart';
import 'crisis_filter.dart';
import 'error_policy.dart';
import 'llm_port.dart';
import 'openers.dart';
import 'silence_policy.dart';
import 'timings.dart';

class CallController extends StateNotifier<CallState> {
  CallController({
    required this.stt,
    required this.tts,
    required this.audio,
    required this.llm,
    required this.wakelock,
    required this.now,
    this.seed,
    this.lastOpener,
    this.gapSinceLast,
  }) : super(const Idle());

  final SttService stt;
  final TtsService tts;
  final AudioSessionService audio;
  final LlmPort llm;
  final WakelockController wakelock;
  final DateTime Function() now;
  final int? seed;
  final String? lastOpener;
  final Duration? gapSinceLast;

  Timer? _countdown;
  Timer? _silenceTimer;
  Duration _silenceElapsed = Duration.zero;
  DateTime? _callStartedAt;

  Duration _computeElapsed() {
    final started = _callStartedAt;
    if (started == null) return Duration.zero;
    return now().difference(started);
  }

  Future<void> handle(CallEvent e) async {
    final s = state;
    switch ((s, e)) {
      case (Idle(), StartCall()):
        state = const Starting(countdown: 3);
        _countdown = Timer.periodic(
          countdownTick,
          (_) => handle(const CountdownTick()),
        );
        await wakelock.enable();
      case (Starting(:final countdown), CountdownTick()):
        if (countdown > 0) {
          state = Starting(countdown: countdown - 1);
        } else {
          _countdown?.cancel();
          _countdown = null;
          _callStartedAt ??= now();
          final slot = slotOf(now(), gapSinceLast: gapSinceLast);
          final text = pickOpener(slot: slot, lastOpener: lastOpener, seed: seed);
          state = AiSpeaking(text: text);
          await audio.configureForTts();
          await tts.speak(text);
        }
      case (AiSpeaking(:final history), TtsComplete() || TtsErrored()):
        await audio.configureForStt();
        await stt.startListening();
        _enterListening(
          history: history,
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (Listening() || Transcribing(), SttPartial(:final text)):
        _cancelSilenceTimer();
        state = Transcribing(
          partial: text,
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (Listening() || Transcribing(), SttFinal(:final text)):
        _cancelSilenceTimer();
        await stt.stopListening();
        final trimmed = text.trim();
        if (trimmed.isNotEmpty && detectCrisis(trimmed)) {
          await handle(const CrisisDetected());
          return;
        }
        if (trimmed.isEmpty) {
          _enterListening(
            history: s.history,
            crisisMode: s.crisisMode,
            soften1Used: s.soften1Used,
            soften2Used: s.soften2Used,
          );
          await stt.startListening();
          return;
        }
        final updated = [...s.history, Message(role: 'user', content: trimmed)];
        state = Thinking(
          retryCount: 0,
          history: updated,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
        unawaited(_askLlm());
      case (Listening() || Transcribing(), SttEmpty()):
        _enterListening(
          history: s.history,
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (Listening() || Transcribing(), SttErrored()):
        _cancelSilenceTimer();
        await stt.cancel();
        _enterListening(
          history: s.history,
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
        await stt.startListening();
      case (Thinking(), LlmFailed(:final error)):
        await _applyLlmAction(error);
      case (
          AiSpeaking() || Listening() || Transcribing() || Thinking(),
          UserEnd(),
        ):
        _cancelSilenceTimer();
        await tts.stop();
        await stt.cancel();
        await _endCall(s);
      case (Starting(), UserCancelStarting()):
        _countdown?.cancel();
        _countdown = null;
        state = const Idle();
      case (ConfirmingEnd(:final before), UserContinue()):
        if (before is Listening) {
          _enterListening(
            history: before.history,
            crisisMode: before.crisisMode,
            soften1Used: before.soften1Used,
            soften2Used: before.soften2Used,
          );
          await audio.configureForStt();
          await stt.startListening();
        } else {
          state = before;
        }
      case (ConfirmingEnd(), UserConfirmEnd()):
        state = Summarizing(
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
        );
        unawaited(_runSummary());
      case (
          AiSpeaking() || Listening() || Transcribing() || Thinking(),
          InterruptionBegan(),
        ):
        _cancelSilenceTimer();
        await tts.stop();
        await stt.cancel();
        state = Paused(
          before: s,
          reason: PauseReason.interruption,
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (
          Paused(reason: PauseReason.interruption, :final before),
          InterruptionEnded(),
        ):
        if (before is Listening) {
          _enterListening(
            history: before.history,
            crisisMode: before.crisisMode,
            soften1Used: before.soften1Used,
            soften2Used: before.soften2Used,
          );
          await audio.configureForStt();
          await stt.startListening();
        } else if (before is AiSpeaking) {
          state = before;
          await audio.configureForTts();
          await tts.speak(before.text);
        } else {
          state = before;
        }
      case (
          AiSpeaking() || Listening() || Transcribing() || Thinking(),
          Backgrounded(),
        ):
        _cancelSilenceTimer();
        await tts.stop();
        await stt.cancel();
        state = Paused(
          before: s,
          reason: PauseReason.backgrounded,
          pausedAt: now(),
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (
          Paused(reason: PauseReason.backgrounded, :final pausedAt),
          Foregrounded(),
        ):
        final startedAt = pausedAt ?? now();
        if (now().difference(startedAt) > bgDiscardTimeout) {
          state = Done(history: s.history);
        }
      // < 10분이면 Paused 유지 (UI가 continue/discard 다이얼로그 노출)
      case (Paused(:final before), UserContinue()):
        if (before is Listening) {
          _enterListening(
            history: before.history,
            crisisMode: before.crisisMode,
            soften1Used: before.soften1Used,
            soften2Used: before.soften2Used,
          );
          await audio.configureForStt();
          await stt.startListening();
        } else {
          state = before;
        }
      case (Paused(), UserDiscard()):
        state = Done(history: s.history);
      case (Listening() || Transcribing(), CrisisDetected()):
        _cancelSilenceTimer();
        await stt.cancel();
        final elapsed = _computeElapsed();
        final resume = Listening(
          firstTurn: false,
          history: s.history,
          elapsed: elapsed,
          crisisMode: true,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
        state = Paused(
          before: resume,
          reason: PauseReason.crisis,
          history: s.history,
          elapsed: elapsed,
          crisisMode: true,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
        await audio.configureForTts();
        await tts.speak(crisisAnnouncement);
      case (
          Paused(reason: PauseReason.crisis, :final before),
          TtsComplete(),
        ):
        if (before is Listening) {
          _enterListening(
            history: before.history,
            crisisMode: before.crisisMode,
            soften1Used: before.soften1Used,
            soften2Used: before.soften2Used,
          );
          await audio.configureForStt();
          await stt.startListening();
        } else {
          state = before;
        }
      default:
        break;
    }
  }

  Future<void> _endCall(CallState s) async {
    final elapsed = _computeElapsed();
    if (elapsed < endConfirmThreshold) {
      state = ConfirmingEnd(
        before: s,
        history: s.history,
        elapsed: elapsed,
        crisisMode: s.crisisMode,
        soften1Used: s.soften1Used,
        soften2Used: s.soften2Used,
      );
    } else {
      state = Summarizing(
        history: s.history,
        elapsed: elapsed,
        crisisMode: s.crisisMode,
      );
      unawaited(_runSummary());
    }
  }

  Future<void> _runSummary() async {
    final s = state;
    if (s is! Summarizing) return;
    final userTurns = s.history.where((m) => m.role == 'user').length;
    if (userTurns < 2) {
      state = const Done();
      return;
    }
    final res = await llm.summarize(s.history);
    final s2 = state;
    if (s2 is! Summarizing) return;
    switch (res) {
      case Ok(:final value):
        final draft = Retrospect(
          id: const Uuid().v4(),
          createdAt: now(),
          durationSec: s2.elapsed.inSeconds,
          turns: _messagesToTurns(s2.history),
          summary: value.summary,
          keywords: value.keywords,
          mood: value.mood,
        );
        state = Done(draft: draft, history: s2.history);
      case Err(error: _):
        state = Done(history: s2.history);
    }
  }

  List<Turn> _messagesToTurns(List<Message> history) {
    final at = _callStartedAt ?? now();
    return history
        .where((m) => m.role == 'user' || m.role == 'assistant')
        .map((m) => Turn(
              speaker: m.role == 'user' ? 'user' : 'ai',
              text: m.content,
              at: at,
            ))
        .toList();
  }

  void _enterListening({
    required List<Message> history,
    required bool crisisMode,
    required bool soften1Used,
    required bool soften2Used,
  }) {
    state = Listening(
      firstTurn: !history.any((m) => m.role == 'user'),
      history: history,
      elapsed: _computeElapsed(),
      crisisMode: crisisMode,
      soften1Used: soften1Used,
      soften2Used: soften2Used,
    );
    _startSilenceTimer();
  }

  void _startSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceElapsed = Duration.zero;
    _silenceTimer = Timer.periodic(silenceTick, (_) {
      final s = state;
      if (s is! Listening) {
        _cancelSilenceTimer();
        return;
      }
      _silenceElapsed += silenceTick;
      final decision = decideSilence(
        elapsedSilence: _silenceElapsed,
        firstTurn: s.firstTurn,
        soften1Used: s.soften1Used,
        soften2Used: s.soften2Used,
      );
      if (decision == SilenceDecision.keepListening) return;
      unawaited(_handleSilenceDecision(decision));
    });
  }

  void _cancelSilenceTimer() {
    _silenceTimer?.cancel();
    _silenceTimer = null;
    _silenceElapsed = Duration.zero;
  }

  Future<void> _handleSilenceDecision(SilenceDecision decision) async {
    final s = state;
    if (s is! Listening) return;
    _cancelSilenceTimer();
    await stt.cancel();
    switch (decision) {
      case SilenceDecision.keepListening:
        return;
      case SilenceDecision.softenPrompt1:
        state = AiSpeaking(
          text: softenPrompt1Text,
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: true,
          soften2Used: s.soften2Used,
        );
        await audio.configureForTts();
        await tts.speak(softenPrompt1Text);
      case SilenceDecision.softenPrompt2:
        state = AiSpeaking(
          text: softenPrompt2Text,
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: true,
        );
        await audio.configureForTts();
        await tts.speak(softenPrompt2Text);
      case SilenceDecision.proposeEnd:
        state = ConfirmingEnd(
          before: s,
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
    }
  }

  Future<void> _askLlm() async {
    final s = state;
    if (s is! Thinking) return;
    final closing = s.elapsed >= closingModeAt;
    final res = await llm.reply(
      history: s.history,
      elapsed: s.elapsed,
      closing: closing,
    );
    final s2 = state;
    if (s2 is! Thinking) return;
    switch (res) {
      case Ok(:final value):
        final history = [
          ...s2.history,
          Message(role: 'assistant', content: value),
        ];
        state = AiSpeaking(
          text: value,
          history: history,
          elapsed: _computeElapsed(),
          crisisMode: s2.crisisMode,
          soften1Used: s2.soften1Used,
          soften2Used: s2.soften2Used,
        );
        await audio.configureForTts();
        await tts.speak(value);
      case Err(:final error):
        await _applyLlmAction(error);
    }
  }

  Future<void> _applyLlmAction(LlmError error) async {
    final s2 = state;
    if (s2 is! Thinking) return;
    final action = decideLlmAction(error, retryCount: s2.retryCount);
    switch (action.kind) {
      case LlmActionKind.retry:
        state = Thinking(
          retryCount: s2.retryCount + 1,
          history: s2.history,
          elapsed: s2.elapsed,
          crisisMode: s2.crisisMode,
          soften1Used: s2.soften1Used,
          soften2Used: s2.soften2Used,
        );
        if (action.delay > Duration.zero) {
          await Future<void>.delayed(action.delay);
        }
        await _askLlm();
      case LlmActionKind.dropToListening:
        _enterListening(
          history: s2.history,
          crisisMode: s2.crisisMode,
          soften1Used: s2.soften1Used,
          soften2Used: s2.soften2Used,
        );
        await audio.configureForStt();
        await stt.startListening();
      case LlmActionKind.fatal:
        state = Fatal(error: error, history: s2.history);
    }
  }

  @override
  set state(CallState value) {
    super.state = value;
    if (value is Done || value is Fatal) {
      _countdown?.cancel();
      _countdown = null;
      _cancelSilenceTimer();
      unawaited(wakelock.disable());
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _silenceTimer?.cancel();
    super.dispose();
  }
}
