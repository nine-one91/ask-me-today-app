import 'dart:async';

import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/core/result.dart';
import 'package:ask_me_today/features/call/call_controller.dart';
import 'package:ask_me_today/features/call/call_event.dart';
import 'package:ask_me_today/features/call/call_state.dart';
import 'package:ask_me_today/features/call/timings.dart';
import 'package:ask_me_today/services/llm_service.dart' show Summary;
import 'package:ask_me_today/services/stt_service.dart';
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
  FakeWakelock? wakelock,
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
      wakelock: wakelock ?? FakeWakelock(),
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
  void bootToAiSpeaking(FakeAsync async, CallController c) {
    c.handle(const StartCall());
    async.elapse(countdownTick * 5);
    async.flushMicrotasks();
  }

  test('AiSpeaking.ttsComplete → Listening(firstTurn=true) + Stt.start', () {
    fakeAsync((async) {
      final stt = FakeStt();
      final audio = FakeAudioSession();
      final c = build(stt: stt, audio: audio);
      bootToAiSpeaking(async, c);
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
      bootToAiSpeaking(async, c);

      c.handle(const TtsErrored(TtsEvent(kind: TtsEventKind.error)));
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect(stt.calls, contains('start'));
    });
  });

  void bootToListening(FakeAsync async, CallController c) {
    bootToAiSpeaking(async, c);
    c.handle(const TtsComplete());
    async.flushMicrotasks();
  }

  test('Listening.SttPartial → Transcribing', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);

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
      bootToListening(async, c);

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
      bootToListening(async, c);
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
      bootToListening(async, c);

      c.handle(const SttEmpty());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
    });
  });

  test('Listening firstTurn=true면 6s에서 softenPrompt1 (4s에는 아직)', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final c = build(tts: tts);
      bootToListening(async, c);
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
      bootToListening(async, c);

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
      bootToListening(async, c);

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
      bootToListening(async, c);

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

  test('Thinking + Timeout 1회 → 재시도 성공 → AiSpeaking', () {
    fakeAsync((async) {
      int n = 0;
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async {
          n++;
          if (n == 1) return const Err<String, LlmError>(LlmTimeout());
          return const Ok<String, LlmError>('응, 말해줘.');
        };
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('한 번 말해봐.'));
      async.flushMicrotasks();
      expect(c.state, isA<Thinking>());
      expect((c.state as Thinking).retryCount, 1);

      async.elapse(llmBackoffBase);
      async.flushMicrotasks();

      expect(c.state, isA<AiSpeaking>());
      expect(n, 2);
    });
  });

  test('Timeout 2회 실패 → Listening drop', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply =
            (_, __, ___) async => const Err<String, LlmError>(LlmTimeout());
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('이건 실패해야 해.'));
      async.flushMicrotasks();
      // 1차 실패 → retry로 재시도 (backoff 500ms)
      async.elapse(llmBackoffBase);
      async.flushMicrotasks();
      // 2차 실패 → retry (backoff 1s)
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      // 3차 실패 → dropToListening

      expect(c.state, isA<Listening>());
    });
  });

  test('429 RateLimited(3s)은 retryAfter만큼 대기 후 재시도', () {
    fakeAsync((async) {
      int n = 0;
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async {
          n++;
          if (n == 1) {
            return const Err<String, LlmError>(
              LlmRateLimited(Duration(seconds: 3)),
            );
          }
          return const Ok<String, LlmError>('ok');
        };
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('응답해줘.'));
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();
      expect(c.state, isA<Thinking>());

      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();

      expect(c.state, isA<AiSpeaking>());
      expect(n, 2);
    });
  });

  test('429 2회 연속 → 첫 번째 retry 후 drop', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async => const Err<String, LlmError>(
              LlmRateLimited(Duration(seconds: 1)),
            );
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('얘기해.'));
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
    });
  });

  test('5xx 2회 실패 → Listening drop', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async =>
            const Err<String, LlmError>(LlmServerError(503));
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('x'));
      async.flushMicrotasks();
      async.elapse(llmBackoffBase);
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
    });
  });

  test('401 Unauthorized → Fatal', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async =>
            const Err<String, LlmError>(LlmUnauthorized());
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('x'));
      async.flushMicrotasks();

      expect(c.state, isA<Fatal>());
      expect((c.state as Fatal).error, isA<LlmUnauthorized>());
    });
  });

  test('LlmNetwork → 즉시 Listening drop', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async =>
            const Err<String, LlmError>(LlmNetwork());
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('x'));
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
    });
  });

  test('BadResponse 1회 재시도 후 실패 → Listening drop', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async =>
            const Err<String, LlmError>(LlmBadResponse('bad'));
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('x'));
      async.flushMicrotasks();
      // 1차 실패 → retry (delay 0)
      async.flushMicrotasks();
      // 2차 실패 → drop
      expect(c.state, isA<Listening>());
    });
  });

  test('SttPartial이 들어오면 침묵 타이머 리셋', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);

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

  test('elapsed < 30s에서 UserEnd → ConfirmingEnd(before)', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final tts = FakeTts();
      final stt = FakeStt();
      final c = build(now: clock.now, tts: tts, stt: stt);
      bootToListening(async, c);
      // elapsed is 0 at this point — bootToListening doesn't advance clock
      clock.advance(const Duration(seconds: 20));

      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, isA<ConfirmingEnd>());
      expect((c.state as ConfirmingEnd).before, isA<Listening>());
      expect(stt.calls, contains('cancel'));
    });
  });

  test('elapsed >= 30s에서 UserEnd → Summarizing', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final c = build(now: clock.now);
      bootToListening(async, c);
      clock.advance(const Duration(seconds: 45));

      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, anyOf(isA<Summarizing>(), isA<Done>()));
    });
  });

  test('AiSpeaking에서 UserEnd → tts.stop 호출', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final tts = FakeTts();
      final c = build(now: clock.now, tts: tts);
      bootToAiSpeaking(async, c);
      clock.advance(const Duration(seconds: 10));

      final spokenBefore = tts.spokenTexts.length;
      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, isA<ConfirmingEnd>());
      // tts.stop() 호출 여부 확인 — FakeTts.stop()은 _speaking=false 설정
      expect(tts.isSpeaking, false);
      expect(tts.spokenTexts.length, spokenBefore);
    });
  });

  test('Thinking에서 UserEnd → 종료 흐름 진입', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async {
          // LLM이 무한 대기
          final completer = Completer<Result<String, LlmError>>();
          return completer.future;
        };
      final c = build(now: clock.now, llm: llm);
      bootToListening(async, c);
      c.handle(const SttFinal('생각 중일 때 종료.'));
      async.flushMicrotasks();
      expect(c.state, isA<Thinking>());

      clock.advance(const Duration(seconds: 20));
      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, isA<ConfirmingEnd>());
    });
  });

  test('Starting 중 UserCancelStarting → Idle', () {
    fakeAsync((async) {
      final c = build();
      c.handle(const StartCall());
      expect(c.state, isA<Starting>());

      c.handle(const UserCancelStarting());
      async.flushMicrotasks();

      expect(c.state, isA<Idle>());
    });
  });

  test('ConfirmingEnd에서 UserContinue → 이전 Listening으로 복귀', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final stt = FakeStt();
      final c = build(now: clock.now, stt: stt);
      bootToListening(async, c);
      clock.advance(const Duration(seconds: 15));

      c.handle(const UserEnd());
      async.flushMicrotasks();
      expect(c.state, isA<ConfirmingEnd>());

      stt.calls.clear();
      c.handle(const UserContinue());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect(stt.calls, contains('start'));
    });
  });

  test('ConfirmingEnd에서 UserConfirmEnd → Summarizing (turns<2이면 Done)', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final c = build(now: clock.now);
      bootToListening(async, c);
      clock.advance(const Duration(seconds: 15));

      c.handle(const UserEnd());
      async.flushMicrotasks();
      expect(c.state, isA<ConfirmingEnd>());

      c.handle(const UserConfirmEnd());
      async.flushMicrotasks();

      expect(c.state, anyOf(isA<Summarizing>(), isA<Done>()));
    });
  });

  // user 2턴을 확보해 Summarizing 조건을 충족시키는 헬퍼
  void buildTwoUserTurns(FakeAsync async, CallController c) {
    c.handle(const SttFinal('첫 번째 답.'));
    async.flushMicrotasks();
    c.handle(const TtsComplete());
    async.flushMicrotasks();
    c.handle(const SttFinal('두 번째 답.'));
    async.flushMicrotasks();
    c.handle(const TtsComplete());
    async.flushMicrotasks();
  }

  test('Summarizing → summaryOk → Done(draft=Retrospect)', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final c = build(now: clock.now);
      bootToListening(async, c);
      buildTwoUserTurns(async, c);

      clock.advance(const Duration(seconds: 45));
      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, isA<Done>());
      final draft = (c.state as Done).draft;
      expect(draft, isNotNull);
      expect(draft!.summary, '요약 샘플.');
      expect(draft.keywords, hasLength(3));
      expect(draft.mood, '🙂');
    });
  });

  test('Summarizing → summaryFail → Done(draft=null)', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final llm = FakeLlmPort()
        ..onSummarize = (_) async => const Err<Summary, LlmError>(
              LlmServerError(500),
            );
      final c = build(now: clock.now, llm: llm);
      bootToListening(async, c);
      buildTwoUserTurns(async, c);

      clock.advance(const Duration(seconds: 45));
      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, isA<Done>());
      expect((c.state as Done).draft, isNull);
    });
  });

  test('user 턴 < 2이면 Summarizing 건너뛰고 Done(null)', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final llm = FakeLlmPort();
      final c = build(now: clock.now, llm: llm);
      bootToListening(async, c);
      // 사용자 턴 0개

      clock.advance(const Duration(seconds: 45));
      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, isA<Done>());
      expect((c.state as Done).draft, isNull);
      expect(llm.summarizeHistories, isEmpty);
    });
  });

  test('AiSpeaking → InterruptionBegan → Paused(interruption)', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final c = build(tts: tts);
      bootToAiSpeaking(async, c);

      c.handle(const InterruptionBegan());
      async.flushMicrotasks();

      expect(c.state, isA<Paused>());
      expect((c.state as Paused).reason, PauseReason.interruption);
      expect((c.state as Paused).before, isA<AiSpeaking>());
      expect(tts.isSpeaking, false);
    });
  });

  test('Paused(interruption) → InterruptionEnded → before 상태 복귀', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);

      c.handle(const InterruptionBegan());
      async.flushMicrotasks();
      expect(c.state, isA<Paused>());

      c.handle(const InterruptionEnded());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
    });
  });

  test('Listening → Backgrounded → Paused(backgrounded, pausedAt=now)', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final c = build(now: clock.now);
      bootToListening(async, c);

      c.handle(const Backgrounded());
      async.flushMicrotasks();

      expect(c.state, isA<Paused>());
      final paused = c.state as Paused;
      expect(paused.reason, PauseReason.backgrounded);
      expect(paused.pausedAt, clock.current);
    });
  });

  test('Paused(backgrounded) 11분 후 Foregrounded → Done', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final c = build(now: clock.now);
      bootToListening(async, c);
      c.handle(const Backgrounded());
      async.flushMicrotasks();

      clock.advance(const Duration(minutes: 11));
      c.handle(const Foregrounded());
      async.flushMicrotasks();

      expect(c.state, isA<Done>());
    });
  });

  test('Paused(backgrounded) 5분 후 Foregrounded → Paused 유지', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final c = build(now: clock.now);
      bootToListening(async, c);
      c.handle(const Backgrounded());
      async.flushMicrotasks();

      clock.advance(const Duration(minutes: 5));
      c.handle(const Foregrounded());
      async.flushMicrotasks();

      expect(c.state, isA<Paused>());
    });
  });

  test('Paused + UserContinue → before(Listening)로 복귀', () {
    fakeAsync((async) {
      final stt = FakeStt();
      final c = build(stt: stt);
      bootToListening(async, c);
      c.handle(const Backgrounded());
      async.flushMicrotasks();

      stt.calls.clear();
      c.handle(const UserContinue());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect(stt.calls, contains('start'));
    });
  });

  test('Paused + UserDiscard → Done(null)', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);
      c.handle(const Backgrounded());
      async.flushMicrotasks();

      c.handle(const UserDiscard());
      async.flushMicrotasks();

      expect(c.state, isA<Done>());
      expect((c.state as Done).draft, isNull);
    });
  });

  test('SttFinal(위기 키워드) → Paused(crisis) + 고정 안내 TTS', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final c = build(tts: tts);
      bootToListening(async, c);

      c.handle(const SttFinal('그냥 죽고 싶어'));
      async.flushMicrotasks();

      expect(c.state, isA<Paused>());
      expect((c.state as Paused).reason, PauseReason.crisis);
      expect((c.state as Paused).crisisMode, true);
      expect(tts.spokenTexts.last, contains('전문 상담'));
    });
  });

  test('Paused(crisis) + TtsComplete → Listening(crisisMode=true)', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);
      c.handle(const SttFinal('자해하고 싶다'));
      async.flushMicrotasks();
      expect(c.state, isA<Paused>());

      c.handle(const TtsComplete());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect((c.state as Listening).crisisMode, true);
    });
  });

  test('CrisisDetected 이벤트 직접 디스패치 — Listening → Paused(crisis)', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);

      c.handle(const CrisisDetected());
      async.flushMicrotasks();

      expect(c.state, isA<Paused>());
      expect((c.state as Paused).reason, PauseReason.crisis);
    });
  });

  test('StartCall 시 wakelock.enable() 호출', () {
    fakeAsync((async) {
      final wl = FakeWakelock();
      final c = build(wakelock: wl);

      c.handle(const StartCall());
      async.flushMicrotasks();

      expect(wl.enableCount, 1);
      expect(wl.enabled, true);
    });
  });

  test('Done 진입 시 wakelock.disable() 호출 + 타이머 정리', () {
    fakeAsync((async) {
      final wl = FakeWakelock();
      final c = build(wakelock: wl);
      bootToListening(async, c);
      expect(wl.enabled, true);

      c.handle(const UserDiscard()); // Paused 없이는 discard 불가이므로 Backgrounded 먼저
      async.flushMicrotasks();
      // UserDiscard only valid from Paused — drive properly
      c.handle(const Backgrounded());
      async.flushMicrotasks();
      c.handle(const UserDiscard());
      async.flushMicrotasks();

      expect(c.state, isA<Done>());
      expect(wl.disableCount, greaterThanOrEqualTo(1));
      expect(wl.enabled, false);
    });
  });

  test('Fatal 진입 시 wakelock.disable() 호출', () {
    fakeAsync((async) {
      final wl = FakeWakelock();
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async =>
            const Err<String, LlmError>(LlmUnauthorized());
      final c = build(wakelock: wl, llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('trigger 401'));
      async.flushMicrotasks();

      expect(c.state, isA<Fatal>());
      expect(wl.disableCount, greaterThanOrEqualTo(1));
    });
  });

  test('Listening에서 SttErrored → Listening 유지 + stt.startListening', () {
    fakeAsync((async) {
      final stt = FakeStt();
      final c = build(stt: stt);
      bootToListening(async, c);
      stt.calls.clear();

      c.handle(const SttErrored(SttError(kind: SttErrorKind.unknown, message: 'x')));
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect(stt.calls, contains('start'));
    });
  });

  test('AiSpeaking에서 UserEnd elapsed>=30s → Summarizing 진입', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final c = build(now: clock.now);
      bootToAiSpeaking(async, c);
      clock.advance(const Duration(seconds: 45));

      c.handle(const UserEnd());
      async.flushMicrotasks();

      expect(c.state, anyOf(isA<Summarizing>(), isA<Done>()));
    });
  });

  test('closing mode: elapsed >= 150s면 llm.reply(closing=true)', () {
    fakeAsync((async) {
      final clock = _Clock(DateTime(2026, 4, 20, 21, 45));
      final closingFlags = <bool>[];
      final llm = FakeLlmPort()
        ..onReply = (_, __, closing) async {
          closingFlags.add(closing);
          return const Ok<String, LlmError>('응.');
        };
      final c = build(now: clock.now, llm: llm);
      bootToListening(async, c);

      // 1st call: elapsed ~0 → closing=false
      c.handle(const SttFinal('첫 번째.'));
      async.flushMicrotasks();
      c.handle(const TtsComplete());
      async.flushMicrotasks();

      clock.advance(closingModeAt + const Duration(seconds: 5));
      c.handle(const SttFinal('두 번째.'));
      async.flushMicrotasks();

      expect(closingFlags, [false, true]);
    });
  });

  test('연속 2턴: history에 user→assistant→user 누적', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async => const Ok<String, LlmError>('응.');
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttFinal('첫 답.'));
      async.flushMicrotasks();
      c.handle(const TtsComplete());
      async.flushMicrotasks();
      c.handle(const SttFinal('두 번째 답.'));
      async.flushMicrotasks();

      // 2번째 reply 호출 시 history: [user1, assistant1, user2]
      expect(llm.replyHistories, hasLength(2));
      expect(llm.replyHistories[1], hasLength(3));
      expect(llm.replyHistories[1][0].role, 'user');
      expect(llm.replyHistories[1][1].role, 'assistant');
      expect(llm.replyHistories[1][2].role, 'user');
    });
  });

  test('Done 상태에서는 StartCall 등 이벤트 무시', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);
      c.handle(const Backgrounded());
      async.flushMicrotasks();
      c.handle(const UserDiscard());
      async.flushMicrotasks();
      expect(c.state, isA<Done>());

      // Done 상태에서 다른 이벤트 무시
      c.handle(const StartCall());
      async.flushMicrotasks();
      expect(c.state, isA<Done>());
    });
  });

  test('Fatal 상태에서도 이벤트 무시', () {
    fakeAsync((async) {
      final llm = FakeLlmPort()
        ..onReply = (_, __, ___) async =>
            const Err<String, LlmError>(LlmUnauthorized());
      final c = build(llm: llm);
      bootToListening(async, c);
      c.handle(const SttFinal('trig'));
      async.flushMicrotasks();
      expect(c.state, isA<Fatal>());

      c.handle(const StartCall());
      async.flushMicrotasks();
      expect(c.state, isA<Fatal>());
    });
  });

  test('Transcribing에서 SttFinal(non-empty) → Thinking', () {
    fakeAsync((async) {
      final llm = FakeLlmPort();
      final c = build(llm: llm);
      bootToListening(async, c);

      c.handle(const SttPartial('오늘'));
      async.flushMicrotasks();
      expect(c.state, isA<Transcribing>());

      c.handle(const SttFinal('오늘 뭐했어'));
      async.flushMicrotasks();

      expect(c.state, anyOf(isA<Thinking>(), isA<AiSpeaking>()));
      expect(llm.replyHistories, isNotEmpty);
    });
  });

  test('opener: 시간대별로 다른 질문 풀에서 선택', () {
    fakeAsync((async) {
      final tts = FakeTts();
      final morning = build(
        tts: tts,
        now: () => DateTime(2026, 4, 20, 8, 0),
      );

      morning.handle(const StartCall());
      async.elapse(countdownTick * 5);
      async.flushMicrotasks();

      expect(morning.state, isA<AiSpeaking>());
      expect(
        tts.spokenTexts.first,
        anyOf(
          contains('오늘 시작은'),
          contains('어떤 기분으로 시작'),
          contains('아침에 떠오른'),
        ),
      );
    });
  });

  test('두 번째 TtsComplete 후 Listening은 firstTurn=false', () {
    fakeAsync((async) {
      final c = build();
      bootToListening(async, c);
      c.handle(const SttFinal('한번 더.'));
      async.flushMicrotasks();
      expect(c.state, isA<AiSpeaking>());

      c.handle(const TtsComplete());
      async.flushMicrotasks();

      expect(c.state, isA<Listening>());
      expect((c.state as Listening).firstTurn, false);
    });
  });
}
