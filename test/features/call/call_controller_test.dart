import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/core/result.dart';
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

  void _bootToListening(FakeAsync async, CallController c) {
    _bootToAiSpeaking(async, c);
    c.handle(const TtsComplete());
    async.flushMicrotasks();
  }

  test('Listening.SttPartial → Transcribing', () {
    fakeAsync((async) {
      final c = build();
      _bootToListening(async, c);

      c.handle(const SttPartial('오늘'));
      async.flushMicrotasks();
      expect(c.state, isA<Transcribing>());
      expect((c.state as Transcribing).partial, '오늘');

      c.handle(const SttPartial('오늘 회의'));
      async.flushMicrotasks();
      expect((c.state as Transcribing).partial, '오늘 회의');
    });
  });

  test('Listening.SttFinal(non-empty) → Thinking → LLM ok → AiSpeaking', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async =>
            const Ok<String, LlmError>('좋아, 그래서 어떤 기분이었어?');
      final c = build(tts: tts, llm: llm);
      _bootToListening(async, c);

      c.handle(const SttFinal('오늘 회의가 잘 됐어.'));
      async.flushMicrotasks();

      expect(c.state, isA<AiSpeaking>());
      expect((c.state as AiSpeaking).text, contains('좋아'));
      expect(tts.spokenTexts.last, contains('좋아'));
      expect(llm.replyHistories, isNotEmpty);
      expect(llm.replyHistories.last.last.role, 'user');
      expect(llm.replyHistories.last.last.content, '오늘 회의가 잘 됐어.');
    });
  });

  test('Listening.SttFinal(empty/whitespace) → Listening으로 복귀', () {
    fakeAsync((async) {
      final stt = FakeStt();
      final c = build(stt: stt);
      _bootToListening(async, c);
      stt.calls.clear();

      c.handle(const SttFinal('   '));
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect(stt.calls, contains('stop'));
      expect(stt.calls, contains('start'));
    });
  });

  test('Listening.SttEmpty → Listening 유지', () {
    fakeAsync((async) {
      final c = build();
      _bootToListening(async, c);

      c.handle(const SttEmpty());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
    });
  });

  test('Listening firstTurn=true면 6s에서 softenPrompt1 (4s에는 아직)', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final c = build(tts: tts);
      _bootToListening(async, c);
      expect((c.state as Listening).firstTurn, true);

      async.elapse(const Duration(seconds: 4));
      async.flushMicrotasks();
      expect(c.state, isA<Listening>());

      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();

      expect(c.state, isA<AiSpeaking>());
      expect((c.state as AiSpeaking).soften1Used, true);
      expect(tts.spokenTexts.last, contains('천천히'));
    });
  });

  test('Listening firstTurn=false면 4s에서 softenPrompt1', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final c = build(tts: tts);
      _bootToListening(async, c);

      // 사용자 발화 1회로 firstTurn=false 만들기
      c.handle(const SttFinal('한마디.'));
      async.flushMicrotasks();
      expect(c.state, isA<AiSpeaking>());
      c.handle(const TtsComplete());
      async.flushMicrotasks();
      expect(c.state, isA<Listening>());
      expect((c.state as Listening).firstTurn, false);

      async.elapse(silenceSoften1);
      async.flushMicrotasks();

      expect(c.state, isA<AiSpeaking>());
      expect((c.state as AiSpeaking).soften1Used, true);
    });
  });

  test('softenPrompt1 이후 8s 무음 → softenPrompt2', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final c = build(tts: tts);
      _bootToListening(async, c);

      async.elapse(silenceSoften1FirstTurn);
      async.flushMicrotasks();
      expect(c.state, isA<AiSpeaking>());
      expect((c.state as AiSpeaking).soften1Used, true);

      c.handle(const TtsComplete());
      async.flushMicrotasks();
      expect((c.state as Listening).soften1Used, true);

      async.elapse(silenceSoften2);
      async.flushMicrotasks();

      expect(c.state, isA<AiSpeaking>());
      expect((c.state as AiSpeaking).soften2Used, true);
      expect(tts.spokenTexts.last, contains('준비'));
    });
  });

  test('두 번 soften 후 15s 무음 → ConfirmingEnd', () {
    fakeAsync((async) {
      final c = build();
      _bootToListening(async, c);

      async.elapse(silenceSoften1FirstTurn);
      async.flushMicrotasks();
      c.handle(const TtsComplete());
      async.flushMicrotasks();

      async.elapse(silenceSoften2);
      async.flushMicrotasks();
      c.handle(const TtsComplete());
      async.flushMicrotasks();

      async.elapse(silenceEndProposal);
      async.flushMicrotasks();

      expect(c.state, isA<ConfirmingEnd>());
    });
  });

  test('SttPartial이 들어오면 침묵 타이머 리셋', () {
    fakeAsync((async) {
      final c = build();
      _bootToListening(async, c);

      // firstTurn=false 만들기
      c.handle(const SttFinal('테스트.'));
      async.flushMicrotasks();
      c.handle(const TtsComplete());
      async.flushMicrotasks();
      expect((c.state as Listening).firstTurn, false);

      // 3s 무음 진행
      async.elapse(const Duration(seconds: 3));
      async.flushMicrotasks();
      expect(c.state, isA<Listening>());

      // partial로 타이머 리셋 → Transcribing
      c.handle(const SttPartial('다시'));
      async.flushMicrotasks();
      expect(c.state, isA<Transcribing>());
    });
  });
}
