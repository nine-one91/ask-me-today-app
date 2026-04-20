// 통화 상태 머신. ARCHITECTURE §7.2 전이표를 이 파일 한 곳에서만 구현한다.
// 위젯은 StateNotifier 구독으로 상태를 렌더하고 handle(event)로 전이시킨다.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/audio_session_service.dart';
import '../../services/stt_service.dart';
import '../../services/tts_service.dart';
import 'call_event.dart';
import 'call_state.dart';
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
      default:
        break;
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }
}
