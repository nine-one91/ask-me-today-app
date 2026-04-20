// 통화 상태 머신. ARCHITECTURE §7.2 전이표를 이 파일 한 곳에서만 구현한다.
// 위젯은 StateNotifier 구독으로 상태를 렌더하고 handle(event)로 전이시킨다.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_error.dart';
import '../../core/result.dart';
import '../../data/models/message.dart';
import '../../services/audio_session_service.dart';
import '../../services/stt_service.dart';
import '../../services/tts_service.dart';
import 'call_event.dart';
import 'call_state.dart';
import 'error_policy.dart';
import 'llm_port.dart';
import 'openers.dart';
import 'timings.dart';

class CallController extends StateNotifier<CallState> {
  CallController({
    required this.stt,
    required this.tts,
    required this.audio,
    required this.llm,
    required this.now,
    this.seed,
    this.lastOpener,
    this.gapSinceLast,
  }) : super(const Idle());

  final SttService stt;
  final TtsService tts;
  final AudioSessionService audio;
  final LlmPort llm;
  final DateTime Function() now;
  final int? seed;
  final String? lastOpener;
  final Duration? gapSinceLast;

  Timer? _countdown;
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
        state = Listening(
          firstTurn: !history.any((m) => m.role == 'user'),
          history: history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (Listening() || Transcribing(), SttPartial(:final text)):
        state = Transcribing(
          partial: text,
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (Listening() || Transcribing(), SttFinal(:final text)):
        await stt.stopListening();
        final trimmed = text.trim();
        if (trimmed.isEmpty) {
          state = Listening(
            firstTurn: !s.history.any((m) => m.role == 'user'),
            history: s.history,
            elapsed: _computeElapsed(),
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
        state = Listening(
          firstTurn: !s.history.any((m) => m.role == 'user'),
          history: s.history,
          elapsed: _computeElapsed(),
          crisisMode: s.crisisMode,
          soften1Used: s.soften1Used,
          soften2Used: s.soften2Used,
        );
      case (Thinking(), LlmFailed(:final error)):
        await _applyLlmAction(error);
      default:
        break;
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
        state = Listening(
          firstTurn: false,
          history: s2.history,
          elapsed: _computeElapsed(),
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
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }
}
