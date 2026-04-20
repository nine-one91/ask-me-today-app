# Phase 2b — CallController State Machine TDD Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `CallController` (`StateNotifier<CallState>`)를 TDD로 완성한다. ARCHITECTURE §7.2 전이표(48개+) 각 행을 **개별 테스트**로 커버한다. Phase 2a의 정책 모듈과 fake 서비스를 전제로 한다.

**Architecture:** `StateNotifier` + 이벤트 큐(sequential). 내부 타이머(`Timer.periodic`/fake_async)와 서비스 스트림 구독 연결. LLM 호출은 `LlmPort`라는 얇은 어댑터 인터페이스로 주입(Phase 1 `LlmService`를 감쌈 — 직접 결합 피해 테스트 용이).

**Tech Stack:** `flutter_riverpod` `StateNotifier`, `fake_async`로 시간 제어, `mocktail` 부분적 사용 가능, Phase 2a fakes.

**Selbstverständlich:** 이 Plan은 Phase 2a 완료 후 시작한다.

---

## Context

`CallController`는 PRD §7.2 표에 나열된 48개+ 전이를 **단일 진실 원천**으로 구현한다. 전이를 여러 파일이나 위젯에 분산시키면 CRITICAL 규칙 위반(ADR 기반 CLAUDE.md §3). 이 Plan은 전이를 의미 있는 묶음 10개로 쪼개 각 묶음을 한 태스크로 다룬다. 각 태스크는 테스트 우선 → 구현 최소 → 커밋 순서.

완료 시 결과물:
- `lib/features/call/call_controller.dart` — `StateNotifier<CallState>` + `handle(CallEvent)` API
- `lib/features/call/llm_port.dart` — LLM 의존성 어댑터 인터페이스
- `test/features/call/call_controller_test.dart` — 전이 50+ 테스트 전부 PASS

Non-goals (이 Plan 밖):
- 서비스 실제 구현 → Phase 2c
- UI (CallScreen) → Phase 3
- 위기 후 요약/아카이브 생성 흐름의 UI 반영 → Phase 3+

---

## File Structure

| 파일 | 책임 |
|------|------|
| `lib/features/call/llm_port.dart` | `abstract class LlmPort` + `LlmServiceAdapter` (Phase 1 LlmService를 감쌈) |
| `lib/features/call/call_controller.dart` | `CallController extends StateNotifier<CallState>` + 이벤트 핸들러 |
| `test/features/call/call_controller_test.dart` | 전이표 각 행 단위 테스트 |
| `test/features/call/fakes.dart` | (Phase 2a에서 생성됨) — `FakeLlmPort` 확장 추가 |

---

## Tasks

### Task 1: `LlmPort` 어댑터 + `CallController` 뼈대 (Idle → Starting → AiSpeaking)

**Files:**
- Create: `lib/features/call/llm_port.dart`
- Create: `lib/features/call/call_controller.dart`
- Create: `test/features/call/call_controller_test.dart`
- Modify: `test/features/call/fakes.dart` (FakeLlmPort 추가)

- [ ] **Step 1: `LlmPort` 작성**

```dart
// lib/features/call/llm_port.dart
//
// CallController가 의존하는 LLM 포트. 직접 LlmService에 결합하면
// 테스트가 HTTP 모킹까지 내려가므로, 이 어댑터를 둬 시그니처만 노출한다.

import '../../core/errors/app_error.dart';
import '../../core/result.dart';
import '../../data/models/message.dart';
import '../../services/llm_service.dart' as svc;

abstract class LlmPort {
  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  });
  Future<Result<svc.Summary, LlmError>> summarize(List<Message> history);
}

class LlmServiceAdapter implements LlmPort {
  LlmServiceAdapter(this._s);
  final svc.LlmService _s;

  @override
  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  }) =>
      _s.reply(history: history, elapsed: elapsed, closing: closing);

  @override
  Future<Result<svc.Summary, LlmError>> summarize(List<Message> history) =>
      _s.summarize(history);
}
```

- [ ] **Step 2: `FakeLlmPort` 추가 (test/features/call/fakes.dart)**

기존 `FakeLlm` 클래스 대신 `LlmPort`를 구현하는 `FakeLlmPort`를 추가한다. (기존 `FakeLlm`의 `Summary` 중복 정의 이슈도 여기서 해결 — `svc.Summary` 재사용.)

```dart
// fakes.dart 상단 import에 추가
import 'package:ask_me_today/features/call/llm_port.dart';
import 'package:ask_me_today/services/llm_service.dart' show Summary;

// 파일 끝에 추가
class FakeLlmPort implements LlmPort {
  Future<Result<String, LlmError>> Function(List<Message>, Duration, bool)? onReply;
  Future<Result<Summary, LlmError>> Function(List<Message>)? onSummarize;

  @override
  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  }) =>
      onReply?.call(history, elapsed, closing) ??
      Future.value(const Ok('ok'));

  @override
  Future<Result<Summary, LlmError>> summarize(List<Message> history) =>
      onSummarize?.call(history) ??
      Future.value(const Ok(Summary(
        summary: 's',
        keywords: ['a', 'b', 'c'],
        mood: '🙂',
      )));
}
```

(Phase 2a에서 임시로 만든 자체 `Summary`/`FakeLlm`은 제거한다.)

- [ ] **Step 3: 최소 컨트롤러 스켈레톤**

```dart
// lib/features/call/call_controller.dart
//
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

  Future<void> handle(CallEvent e) async {
    final s = state;
    switch ((s, e)) {
      case (Idle(), StartCall()):
        state = const Starting(countdown: 3);
        _countdown = Timer.periodic(countdownTick, (_) => handle(const CountdownTick()));
      case (Starting(:final countdown), CountdownTick()):
        if (countdown > 0) {
          state = Starting(countdown: countdown - 1);
        } else {
          _countdown?.cancel();
          final slot = slotOf(now(), gapSinceLast: gapSinceLast);
          final text = pickOpener(slot: slot, lastOpener: lastOpener, seed: seed);
          state = AiSpeaking(text: text);
          await audio.configureForTts();
          await tts.speak(text);
        }
      default:
        // 미정의 전이 — Phase 2b 후속 태스크에서 채운다.
        break;
    }
  }

  @override
  void dispose() {
    _countdown?.cancel();
    super.dispose();
  }
}
```

- [ ] **Step 4: 카운트다운 + 첫 발화 테스트**

```dart
// test/features/call/call_controller_test.dart
import 'package:ask_me_today/features/call/call_controller.dart';
import 'package:ask_me_today/features/call/call_event.dart';
import 'package:ask_me_today/features/call/call_state.dart';
import 'package:ask_me_today/features/call/timings.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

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
  test('Idle → Starting(3) → tick ×3 → AiSpeaking(첫 질문)', () {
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
}
```

- [ ] **Step 5: 실행 → GREEN + 커밋**

```bash
flutter test test/features/call/call_controller_test.dart
git add lib/features/call/llm_port.dart lib/features/call/call_controller.dart \
        test/features/call/call_controller_test.dart test/features/call/fakes.dart
git commit -m "feat(call): skeleton CallController with Idle→Starting→AiSpeaking + fake_async test"
```

---

### Task 2: AiSpeaking 처리 (ttsComplete → Listening, ttsError → Listening)

**Files:**
- Modify: `lib/features/call/call_controller.dart`, `test/features/call/call_controller_test.dart`

- [ ] **Step 1: 테스트 추가**

```dart
test('AiSpeaking.ttsComplete → Listening(firstTurn=true) + Stt.start', () {
  fakeAsync((async) {
    final stt = FakeStt();
    final audio = FakeAudioSession();
    final c = build(stt: stt, audio: audio);
    c.handle(const StartCall());
    async.elapse(countdownDuration + countdownTick);
    async.flushMicrotasks();
    expect(c.state, isA<AiSpeaking>());

    c.handle(const TtsComplete());
    async.flushMicrotasks();

    expect(c.state, isA<Listening>());
    expect((c.state as Listening).firstTurn, true);
    expect(stt.calls.contains('start'), true);
    expect(audio.calls.contains('forStt'), true);
  });
});
```

- [ ] **Step 2: 구현 추가**

`CallController.handle`의 switch에 추가:

```dart
case (AiSpeaking(), TtsComplete()):
  await audio.configureForStt();
  await stt.startListening();
  state = Listening(firstTurn: state.history.isEmpty, history: state.history);
case (AiSpeaking(), TtsErrored()):
  // 텍스트 자막으로만 처리했다고 가정 → 바로 Listening
  await audio.configureForStt();
  await stt.startListening();
  state = Listening(firstTurn: state.history.isEmpty, history: state.history);
```

- [ ] **Step 3: 통과 + 커밋**

```bash
flutter test test/features/call/call_controller_test.dart
git commit -am "feat(call): ttsComplete/ttsError → Listening transitions"
```

---

### Task 3: Listening → Transcribing → Thinking 사이클 + LLM success → AiSpeaking

- [ ] **Step 1: 테스트**

```dart
test('Listening.sttPartial → Transcribing, sttFinal → Thinking(0)', () async {
  final stt = FakeStt();
  final llm = FakeLlmPort();
  final tts = FakeTts();
  final c = build(stt: stt, tts: tts, llm: llm);

  await c.handle(const StartCall());
  // 카운트다운을 실시간으로 기다리지 않고 fakeAsync 쓰면 더 좋지만 여기선 생략.
  // 실제 구현에서는 fakeAsync로 묶어 테스트.
});
```

(자세한 구현과 테스트 패턴은 Task 1의 `fakeAsync` 예시를 따른다.)

- [ ] **Step 2: Listening/Transcribing/Thinking 전이 구현**

```dart
case (Listening(), SttPartial(:final text)):
  state = Transcribing(partial: text, history: state.history);
case (Listening() || Transcribing(), SttFinal(:final text)):
  if (text.trim().isEmpty) {
    state = Listening(firstTurn: false, history: state.history);
    return;
  }
  final updated = [...state.history, Message(role: 'user', content: text)];
  state = Thinking(retryCount: 0, history: updated, elapsed: state.elapsed);
  unawaited(_askLlm());
```

`_askLlm`:

```dart
Future<void> _askLlm() async {
  final s = state;
  if (s is! Thinking) return;
  final closing = s.elapsed >= closingModeAt;
  final res = await llm.reply(history: s.history, elapsed: s.elapsed, closing: closing);
  res.when(
    ok: (text) {
      final history = [...s.history, Message(role: 'assistant', content: text)];
      state = AiSpeaking(
        text: text,
        history: history,
        elapsed: s.elapsed,
        crisisMode: s.crisisMode,
      );
      audio.configureForTts();
      tts.speak(text);
    },
    err: (e) {
      handle(LlmFailed(e));
    },
  );
}
```

- [ ] **Step 3: 성공 경로 테스트 추가 + 통과 + 커밋**

```bash
flutter test test/features/call/call_controller_test.dart
git commit -am "feat(call): stt→thinking→llm→ai speaking cycle"
```

---

### Task 4: Silence policy integration (4s soften1, 8s soften2, 15s endProposal)

- [ ] **Step 1: 침묵 타이머 + 정책 호출 구현**

`Listening` 진입 시 `Timer.periodic(100ms)`로 경과를 측정하고 `decideSilence`를 호출. 결과가 `softenPrompt1`이면 TTS 발화 후 `soften1Used=true`로 `AiSpeaking` 전이, `softenPrompt2`도 동일, `proposeEnd`면 `ConfirmingEnd(before: Listening)`.

- [ ] **Step 2: 테스트 (fakeAsync)**

```dart
test('Listening 4s 무음 → softenPrompt1 (TTS 발화)', () {
  fakeAsync((async) {
    // ...
    async.elapse(silenceSoften1);
    expect(c.state, isA<AiSpeaking>());
    expect(tts.spokenTexts.last, contains('천천히'));
  });
});
test('Listening 8s (soften1 이후) → softenPrompt2', ...);
test('Listening 15s → ConfirmingEnd', ...);
test('Listening firstTurn=true면 6s에서 soften1', ...);
```

- [ ] **Step 3: 통과 + 커밋**

---

### Task 5: LLM error retries (Timeout/429/5xx/BadResponse) + dropToListening

- [ ] **Step 1: `_askLlm`에 error_policy 통합**

```dart
err: (e) async {
  final s2 = state;
  if (s2 is! Thinking) return;
  final action = decideLlmAction(e, retryCount: s2.retryCount);
  switch (action.kind) {
    case LlmActionKind.retry:
      state = Thinking(retryCount: s2.retryCount + 1, history: s2.history, elapsed: s2.elapsed);
      await Future.delayed(action.delay);
      await _askLlm();
    case LlmActionKind.dropToListening:
      state = Listening(firstTurn: false, history: s2.history, elapsed: s2.elapsed);
      await stt.startListening();
    case LlmActionKind.fatal:
      state = Fatal(error: e, history: s2.history);
  }
},
```

- [ ] **Step 2: 테스트**

```dart
test('Thinking + Timeout → retry 1회 → 성공 → AiSpeaking', ...);
test('Timeout 2번 실패 → Listening 복귀', ...);
test('429 RateLimited(3s) → 3s 대기 후 retry', ...);
test('5xx 2번 실패 → Listening 복귀', ...);
test('BadResponse 1회 재시도 후 실패 → Listening', ...);
```

- [ ] **Step 3: 통과 + 커밋**

---

### Task 6: LLM Fatal (401) + Network drop

- [ ] **Step 1: 테스트**

```dart
test('401 Unauthorized → Fatal', ...);
test('Network error → 즉시 Listening drop', ...);
```

- [ ] **Step 2: (이미 구현된 action.fatal/dropToListening으로 커버됨 — 추가 구현 없이 통과 확인)**

- [ ] **Step 3: 커밋**

---

### Task 7: End call (UserEnd → ConfirmingEnd if <30s else Summarizing)

- [ ] **Step 1: 테스트**

```dart
test('elapsed 20s에서 UserEnd → ConfirmingEnd(before)', ...);
test('elapsed 45s에서 UserEnd → Summarizing', ...);
test('AiSpeaking에서 UserEnd → TTS.stop, 동일 규칙', ...);
test('Thinking에서 UserEnd → 현재 호출 취소, 동일 규칙', ...);
```

- [ ] **Step 2: 구현**

```dart
case (AiSpeaking() || Listening() || Transcribing() || Thinking() || Paused(), UserEnd()):
  await tts.stop();
  await stt.cancel();
  if (state.elapsed < endConfirmThreshold) {
    state = ConfirmingEnd(before: state, history: state.history);
  } else {
    state = Summarizing(history: state.history, elapsed: state.elapsed);
    unawaited(_runSummary());
  }
```

- [ ] **Step 3: 통과 + 커밋**

---

### Task 8: ConfirmingEnd → Continue/ConfirmEnd

- [ ] **Step 1: 테스트 + 구현**

```dart
case (ConfirmingEnd(:final before), UserContinue()):
  state = before;
case (ConfirmingEnd(), UserConfirmEnd()):
  state = Summarizing(history: state.history, elapsed: state.elapsed);
  unawaited(_runSummary());
```

- [ ] **Step 2: 커밋**

---

### Task 9: Summarizing → Done/Fatal + turnsTooFew

- [ ] **Step 1: `_runSummary` 구현**

```dart
Future<void> _runSummary() async {
  final s = state;
  if (s is! Summarizing) return;
  final userTurns = s.history.where((m) => m.role == 'user').length;
  if (userTurns < 2) {
    state = const Done();
    return;
  }
  final res = await llm.summarize(s.history);
  res.when(
    ok: (summary) {
      final draft = Retrospect(
        id: _newId(),
        createdAt: now(),
        durationSec: s.elapsed.inSeconds,
        turns: _messagesToTurns(s.history),
        summary: summary.summary,
        keywords: summary.keywords,
        mood: summary.mood,
      );
      state = Done(draft: draft);
    },
    err: (_) {
      state = const Done();
    },
  );
}
```

- [ ] **Step 2: 테스트 (최소 3건)**

```dart
test('Summarizing → summaryOk → Done(draft=..)', ...);
test('Summarizing → summaryFail → Done(draft=null)', ...);
test('turns<2이면 즉시 Done(null)', ...);
```

- [ ] **Step 3: 커밋**

---

### Task 10: Interruption/Paused/Foregrounded + 10min discard

- [ ] **Step 1: 구현**

```dart
case (AiSpeaking() || Listening() || Transcribing() || Thinking(), InterruptionBegan()):
  await tts.stop();
  await stt.cancel();
  state = Paused(before: state, reason: PauseReason.interruption, history: state.history);
case (Paused(:final before, reason: PauseReason.interruption), InterruptionEnded()):
  state = before; // AwaitingUser 다이얼로그는 UI에서 처리
case (AiSpeaking() || Listening() || Thinking(), Backgrounded()):
  await tts.stop();
  await stt.cancel();
  state = Paused(
    before: state,
    reason: PauseReason.backgrounded,
    history: state.history,
    pausedAt: now(),
  );
case (Paused(reason: PauseReason.backgrounded, :final pausedAt), Foregrounded()):
  final diff = now().difference(pausedAt ?? now());
  if (diff > bgDiscardTimeout) {
    state = const Done();
  } else {
    // AwaitingUser 다이얼로그 표출 — 여기서는 before를 UserContinue로 복귀시키는 게 아니라
    // UserContinue/UserDiscard 이벤트를 기다린다. 별도 상태 없이 Paused 유지하는 편이 단순하다.
    // 구현 상 pausedAt을 0으로 리셋해 "대기 중"임을 표시할 수 있다.
  }
case (Paused(:final before), UserContinue()):
  state = before;
case (Paused(), UserDiscard()):
  state = const Done();
```

- [ ] **Step 2: 테스트 6건 (전이별)**

```dart
test('AiSpeaking → InterruptionBegan → Paused(interruption)', ...);
test('Paused(interruption) → InterruptionEnded → before', ...);
test('Listening → Backgrounded → Paused(backgrounded, pausedAt=now)', ...);
test('Paused(backgrounded) 11분 → Foregrounded → Done(null)', ...);
test('Paused(backgrounded) 5분 → Foregrounded → Paused 유지(다이얼로그 대기)', ...);
test('Paused → UserDiscard → Done(null)', ...);
```

- [ ] **Step 3: 커밋**

---

### Task 11: Crisis detected → Paused(crisis) → Listening(crisisMode)

- [ ] **Step 1: 구현**

```dart
case (Listening() || Transcribing(), CrisisDetected()):
  await stt.cancel();
  state = Paused(before: Listening(firstTurn: false, crisisMode: true, history: state.history),
      reason: PauseReason.crisis, history: state.history, crisisMode: true);
  await audio.configureForTts();
  await tts.speak(crisisAnnouncement);
case (Paused(reason: PauseReason.crisis, :final before), TtsComplete()):
  await audio.configureForStt();
  await stt.startListening();
  state = before; // Listening(crisisMode=true)
```

- [ ] **Step 2: 테스트 2건**

```dart
test('Listening에서 CrisisDetected → Paused(crisis) + 고정 안내 TTS', ...);
test('Paused(crisis) + ttsComplete → Listening(crisisMode=true)', ...);
```

- [ ] **Step 3: 커밋**

---

### Task 12: Wakelock + 리소스 정리 on Done/Fatal

- [ ] **Step 1: 구현**

```dart
// state 변경 후 훅
void _onLeave(CallState prev, CallState next) {
  if (next is Done || next is Fatal) {
    WakelockPlus.disable();  // Phase 2c에서 실제 래퍼 주입. 여기서는 콜백으로 추상화.
    _countdown?.cancel();
    _silenceTimer?.cancel();
  }
}
```

더 테스트 친화적으로는 `WakelockController`를 주입해 `enable/disable` 호출을 검증한다.

- [ ] **Step 2: 테스트**

```dart
test('Done 진입 시 wakelock.disable 호출', ...);
test('Fatal 진입 시 wakelock.disable 호출', ...);
```

- [ ] **Step 3: 커밋**

---

### Task 13: 최종 verification + 감사

- [ ] **Step 1: 전체 테스트**

```bash
flutter test
```

Expected: 단위 테스트 총 60+ 전부 통과.

- [ ] **Step 2: 전이 커버리지 감사**

`test/features/call/call_controller_test.dart`의 `test(...)` 수를 세어 ARCHITECTURE §7.2 표 행 수(48+) 이상인지 확인.

```bash
grep -c "^  test(" test/features/call/call_controller_test.dart
```

Expected: ≥ 48

- [ ] **Step 3: `lib/features/call/` Duration 하드코딩 감사**

```bash
grep -rn "Duration(" lib/features/call/ | grep -v timings.dart
```

Expected: 비어 있음.

- [ ] **Step 4: Phase 2b 완료 마커**

```bash
git commit --allow-empty -m "chore(phase-2b): CallController + 48+ transition tests done"
```

---

## Verification

- [ ] `flutter analyze` 0 issues
- [ ] `flutter test` 전체 PASS
- [ ] 전이 테스트 48개+ 카운트 충족
- [ ] 시간 상수 하드코딩 없음
- [ ] Wakelock/타이머/스트림 구독 해제 검증 (Done/Fatal 시)

## 다음 Plan

- **Phase 2c** — 서비스 구현체: `speech_to_text`/`flutter_tts`/`audio_session`/`connectivity_plus`/`permission_handler` 어댑터. DI 업데이트. 실기기 smoke (Wakelock 동작 포함).
- **Phase 3** — 화면 구현 (Permission → Home → Call → Summary → Detail).
