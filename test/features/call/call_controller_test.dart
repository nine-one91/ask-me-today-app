import 'package:ask_me_today/features/call/call_controller.dart';
import 'package:ask_me_today/features/call/call_event.dart';
import 'package:ask_me_today/features/call/call_state.dart';
import 'package:ask_me_today/features/call/timings.dart';
import 'package:ask_me_today/services/tts_service.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

class _Clock {
  _Clock(this.current);
  DateTime current;
  DateTime now() => current;
  void advance(Duration d) => current = current.add(d);
}

CallController build({
  FakeStt? stt,
  FakeTts? tts,
  FakeAudioSession? audio,
  FakeLlmPort? llm,
  DateTime Function()? now,
  int? seed,
  String? lastOpener,
  Duration? gap,
}) =>
    CallController(
      stt: stt ?? FakeStt(),
      tts: tts ?? FakeTts(),
      audio: audio ?? FakeAudioSession(),
      llm: llm ?? FakeLlmPort(),
      now: now ?? () => DateTime(2026, 4, 20, 21, 45),
      seed: seed ?? 0,
      lastOpener: lastOpener,
      gapSinceLast: gap,
    );

void main() {
  test('Idle → Starting(3) → tick ×4 → AiSpeaking(첫 질문)', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final audio = FakeAudioSession();
      final c = build(tts: tts, audio: audio);
      c.handle(const StartCall());
      expect(c.state, isA<Starting>().having((s) => s.countdown, 'n', 3));

      async.elapse(countdownTick);
      expect((c.state as Starting).countdown, 2);
      async.elapse(countdownTick);
      expect((c.state as Starting).countdown, 1);
      async.elapse(countdownTick);
      expect((c.state as Starting).countdown, 0);
      async.elapse(countdownTick);
      async.flushMicrotasks();

      expect(c.state, isA<AiSpeaking>());
      expect(tts.spokenTexts, isNotEmpty);
      expect(audio.calls, contains('forTts'));
    });
  });

  // Test helper: drive Idle → AiSpeaking(opener) synchronously under fakeAsync.
  void _bootToAiSpeaking(FakeAsync async, CallController c) {
    c.handle(const StartCall());
    async.elapse(countdownTick * 5);
    async.flushMicrotasks();
  }

  test('AiSpeaking.ttsComplete → Listening(firstTurn=true) + Stt.start', () {
    fakeAsync((async) {
      final stt = FakeStt();
      final audio = FakeAudioSession();
      final c = build(stt: stt, audio: audio);
      _bootToAiSpeaking(async, c);
      expect(c.state, isA<AiSpeaking>());

      c.handle(const TtsComplete());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect((c.state as Listening).firstTurn, true);
      expect(stt.calls, contains('start'));
      expect(audio.calls, contains('forStt'));
    });
  });

  test('AiSpeaking.ttsErrored도 Listening으로 전이 (자막 fallback)', () {
    fakeAsync((async) {
      final stt = FakeStt();
      final c = build(stt: stt);
      _bootToAiSpeaking(async, c);

      c.handle(const TtsErrored(TtsEvent(kind: TtsEventKind.error)));
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect(stt.calls, contains('start'));
    });
  });
}
