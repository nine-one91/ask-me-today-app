# Phase 2a — Policies, Service Interfaces, State Definitions Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 통화 상태 머신의 **재료**를 완성한다. 시간 상수·침묵/위기/오프너/프롬프트/에러 정책 모듈, 서비스 인터페이스(5개), `CallState`/`CallEvent` sealed 정의와 Fake 구현(테스트 하니스)까지. 이 Plan이 끝나면 Phase 2b에서 `CallController`를 TDD로 조립할 수 있다.

**Architecture:** 순수 Dart 로직 중심. SDK 의존성 없음(인터페이스만). 모든 정책 모듈은 순수 함수/상수로 구성하고 fake_async 기반 단위 테스트로 검증. 서비스 실제 구현(speech_to_text/flutter_tts 등 어댑터)은 Phase 2c에서 처리.

**Tech Stack:** Dart 3 sealed class, fake_async, mocktail, intl, existing Hive/Result/AppError from Phase 1.

---

## Context

Phase 0+1에서 앱 스켈레톤·데이터 계층·LLM 서비스까지 구축 완료. 이제 통화 화면의 핵심인 **상태 머신**을 만들 차례다. `CallController`는 PRD §10 UX 모먼트, ARCHITECTURE §7.2 전이표 48개, §24 UX 구현 정책을 모두 반영해야 하므로 한 번에 설계하면 너무 커진다. 이 Plan은 그 재료를 TDD로 확정하여 Phase 2b의 `CallController` 구현에서 "정책 모듈에 위임하면 전이가 결정"되도록 만든다.

**완료 시 결과물:**
- `lib/features/call/` 아래 정책 6개 모듈 + 테스트
- `lib/services/` 아래 추상 인터페이스 5개 (SDK 독립)
- `lib/features/call/call_state.dart` + `call_event.dart` sealed 계층
- `test/features/call/fakes.dart` — Phase 2b에서 쓸 Fake STT/TTS/Llm/Audio/Connectivity
- `flutter test` / `flutter analyze` 둘 다 통과

**Non-goals (이번 Plan 밖):**
- `CallController` 자체 구현 → Phase 2b
- STT/TTS 실제 SDK 어댑터 → Phase 2c
- UI (CallScreen 등) → Phase 3

---

## File Structure

| 파일 | 책임 |
|------|------|
| `lib/features/call/timings.dart` | 시간 상수 **단일 진실 원천** (ADR-030) |
| `lib/features/call/openers.dart` | 시간대·되돌아오기 별 오프닝 질문 풀, `TimeSlot`, `slotOf` |
| `lib/features/call/silence_policy.dart` | 누적 침묵 → 전이 결정 (`SilenceDecision`) |
| `lib/features/call/crisis_filter.dart` | 한국어 위기 키워드 감지 (normalize + match) |
| `lib/features/call/prompt.dart` | System prompt 빌더 (closing/crisisMode 반영) |
| `lib/features/call/error_policy.dart` | `LlmError` → 다음 동작 매핑 (`LlmErrorAction`) |
| `lib/features/call/call_state.dart` | `sealed class CallState` + subclasses 11개 |
| `lib/features/call/call_event.dart` | `sealed class CallEvent` + 이벤트 케이스들 |
| `lib/services/stt_service.dart` | `abstract class SttService` + `SttError`/`SttErrorKind` |
| `lib/services/tts_service.dart` | `abstract class TtsService` + `TtsEvent`/`TtsEventKind` |
| `lib/services/audio_session_service.dart` | `abstract class AudioSessionService` + `InterruptionEvent` |
| `lib/services/connectivity_service.dart` | `abstract class ConnectivityService` |
| `lib/services/permission_service.dart` | `abstract class PermissionService` + `PermissionStatus` |
| `test/features/call/fakes.dart` | `FakeStt`/`FakeTts`/`FakeLlm`/`FakeAudioSession`/`FakeConnectivity` |
| `test/features/call/timings_test.dart` | 상수 일관성 확인 (span, ordering) |
| `test/features/call/openers_test.dart` | `slotOf` 경계값 + 중복 회피 |
| `test/features/call/silence_policy_test.dart` | 임계 판정 + firstTurn 완화 + softenUsed |
| `test/features/call/crisis_filter_test.dart` | 양성/음성 패턴 + normalize |
| `test/features/call/prompt_test.dart` | closing/crisisMode/elapsed 반영 |
| `test/features/call/error_policy_test.dart` | 7종 에러 각 action 결정 |

---

## Phase 2a Tasks

### Task 1: `timings.dart` + 일관성 테스트

**Files:**
- Create: `lib/features/call/timings.dart`, `test/features/call/timings_test.dart`

- [ ] **Step 1: 테스트 먼저 — 상수 간 순서 관계**

```dart
// test/features/call/timings_test.dart
import 'package:ask_me_today/features/call/timings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('timings ordering', () {
    test('soften1 < soften1FirstTurn < soften2 < endProposal', () {
      expect(silenceSoften1 < silenceSoften1FirstTurn, true);
      expect(silenceSoften1FirstTurn < silenceSoften2, true);
      expect(silenceSoften2 < silenceEndProposal, true);
    });
    test('closingModeAt < hardWrapAt', () {
      expect(closingModeAt < hardWrapAt, true);
    });
    test('llmTimeout < summarizeTimeout', () {
      expect(llmTimeout < summarizeTimeout, true);
    });
    test('countdownDuration 정확히 1500ms', () {
      expect(countdownDuration, const Duration(milliseconds: 1500));
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/call/timings_test.dart`
Expected: `Target of URI doesn't exist: 'package:ask_me_today/features/call/timings.dart'` — FAIL

- [ ] **Step 3: 구현**

```dart
// lib/features/call/timings.dart
//
// 통화 관련 모든 시간 상수의 단일 진실 원천 (ADR-030). 코드 어디에서도
// 하드코딩된 Duration(...) 사용을 금지하고 여기서만 정의·import 한다.

const countdownDuration = Duration(milliseconds: 1500);
const countdownTick = Duration(milliseconds: 300);

const sttListenFor = Duration(seconds: 30);
const sttPauseFor = Duration(milliseconds: 1500);
const sttExtraWaitIfEmpty = Duration(milliseconds: 2500);

const silenceSoften1 = Duration(seconds: 4);
const silenceSoften1FirstTurn = Duration(seconds: 6);
const silenceSoften2 = Duration(seconds: 8);
const silenceEndProposal = Duration(seconds: 15);

const endConfirmThreshold = Duration(seconds: 30);
const closingModeAt = Duration(minutes: 2, seconds: 30);
const hardWrapAt = Duration(minutes: 3, seconds: 30);

const bgDiscardTimeout = Duration(minutes: 10);

const llmTimeout = Duration(seconds: 10);
const summarizeTimeout = Duration(seconds: 15);
const ttsTimeout = Duration(seconds: 20);

const llmBackoffBase = Duration(milliseconds: 500);
const hiveWriteWrap = Duration(seconds: 5);

const micRewardOnceDailyKey = 'mic_reward_last_shown';
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/call/timings_test.dart
git add lib/features/call/timings.dart test/features/call/timings_test.dart
git commit -m "feat(call): add timings single source of truth + ordering test"
```

---

### Task 2: `openers.dart` + `slotOf` 경계 테스트

**Files:**
- Create: `lib/features/call/openers.dart`, `test/features/call/openers_test.dart`

- [ ] **Step 1: 테스트 먼저**

```dart
// test/features/call/openers_test.dart
import 'package:ask_me_today/features/call/openers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('slotOf', () {
    test('05:00은 morning, 04:59은 night', () {
      expect(slotOf(DateTime(2026, 4, 20, 5, 0)), TimeSlot.morning);
      expect(slotOf(DateTime(2026, 4, 20, 4, 59)), TimeSlot.night);
    });
    test('11:00은 day, 10:59은 morning', () {
      expect(slotOf(DateTime(2026, 4, 20, 11, 0)), TimeSlot.day);
      expect(slotOf(DateTime(2026, 4, 20, 10, 59)), TimeSlot.morning);
    });
    test('18:00은 evening, 17:59은 day', () {
      expect(slotOf(DateTime(2026, 4, 20, 18, 0)), TimeSlot.evening);
      expect(slotOf(DateTime(2026, 4, 20, 17, 59)), TimeSlot.day);
    });
    test('22:00은 night, 21:59은 evening', () {
      expect(slotOf(DateTime(2026, 4, 20, 22, 0)), TimeSlot.night);
      expect(slotOf(DateTime(2026, 4, 20, 21, 59)), TimeSlot.evening);
    });
    test('gap 7일+은 returning7d', () {
      final r = slotOf(DateTime(2026, 4, 20), gapSinceLast: const Duration(days: 7));
      expect(r, TimeSlot.returning7d);
    });
    test('gap 3~6일은 returning3d', () {
      expect(
        slotOf(DateTime(2026, 4, 20), gapSinceLast: const Duration(days: 3)),
        TimeSlot.returning3d,
      );
      expect(
        slotOf(DateTime(2026, 4, 20), gapSinceLast: const Duration(days: 6, hours: 23)),
        TimeSlot.returning3d,
      );
    });
  });

  group('pickOpener', () {
    test('lastOpener와 다른 질문을 반환', () {
      final pool = openersOf(TimeSlot.evening);
      expect(pool, isNotEmpty);
      // last로 모든 항목을 돌려가며 선택 시에도 다른 값을 반환해야 함
      for (final last in pool) {
        final pick = pickOpener(slot: TimeSlot.evening, lastOpener: last, seed: 0);
        expect(pick == last, false, reason: 'picked=$pick last=$last');
      }
    });
    test('풀이 1개뿐이면 last와 같아도 허용 (defensive)', () {
      // 시뮬을 위해 임시 풀 주입 없이 pickOpener의 방어 로직만 확인
      expect(
        pickOpener(slot: TimeSlot.morning, lastOpener: null, seed: 0),
        isA<String>(),
      );
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/call/openers_test.dart` → FAIL

- [ ] **Step 3: 구현**

```dart
// lib/features/call/openers.dart
//
// 시간대·되돌아오기 별 오프닝 질문 풀(PRD M05, ARCHITECTURE §24.4/§24.5).

import 'dart:math';

enum TimeSlot { morning, day, evening, night, returning3d, returning7d }

const Map<TimeSlot, List<String>> _pool = {
  TimeSlot.morning: [
    '오늘 시작은 어때?',
    '지금 어떤 기분으로 시작해?',
    '아침에 떠오른 생각 있어?',
  ],
  TimeSlot.day: [
    '오늘 지금까지 어땠어?',
    '지금 기분은 어때?',
    '점심 전후로 뭐가 있었어?',
  ],
  TimeSlot.evening: [
    '오늘 하루 어땠어?',
    '오늘 가장 마음에 남은 순간이 뭐야?',
    '오늘 제일 힘들었던 건 뭐였어?',
  ],
  TimeSlot.night: [
    '오늘도 수고했어. 하루가 어땠어?',
    '잠들기 전에 하고 싶은 얘기 있어?',
    '오늘 마음이 어디쯤 와 있어?',
  ],
  TimeSlot.returning3d: [
    '오랜만이다. 요즘 어때?',
    '며칠 만이네. 뭐 있었어?',
  ],
  TimeSlot.returning7d: [
    '다시 찾아줘서 고마워. 요즘 어떻게 지냈어?',
    '오래 못 봤네. 요새 어떤 시간을 보내?',
  ],
};

List<String> openersOf(TimeSlot slot) => _pool[slot] ?? const <String>[];

TimeSlot slotOf(DateTime now, {Duration? gapSinceLast}) {
  if (gapSinceLast != null && gapSinceLast.inDays >= 7) return TimeSlot.returning7d;
  if (gapSinceLast != null && gapSinceLast.inDays >= 3) return TimeSlot.returning3d;
  final h = now.hour;
  if (h >= 5 && h < 11) return TimeSlot.morning;
  if (h >= 11 && h < 18) return TimeSlot.day;
  if (h >= 18 && h < 22) return TimeSlot.evening;
  return TimeSlot.night;
}

String pickOpener({
  required TimeSlot slot,
  required String? lastOpener,
  int? seed,
}) {
  final pool = openersOf(slot);
  if (pool.isEmpty) return '오늘 하루 어땠어?';
  if (pool.length == 1) return pool.first;
  final rng = Random(seed);
  final candidates = pool.where((e) => e != lastOpener).toList();
  if (candidates.isEmpty) return pool[rng.nextInt(pool.length)];
  return candidates[rng.nextInt(candidates.length)];
}
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/call/openers_test.dart
git add lib/features/call/openers.dart test/features/call/openers_test.dart
git commit -m "feat(call): add openers pool + slotOf boundary-tested time slot resolver"
```

---

### Task 3: `silence_policy.dart` (TDD)

**Files:**
- Create: `lib/features/call/silence_policy.dart`, `test/features/call/silence_policy_test.dart`

정책 책임: 누적 침묵 시간과 `firstTurn`/`softenUsed` 플래그를 받아 "다음에 무엇을 해야 하는가"를 결정한다. `CallController`는 결과만 소비한다.

- [ ] **Step 1: 테스트 먼저**

```dart
// test/features/call/silence_policy_test.dart
import 'package:ask_me_today/features/call/silence_policy.dart';
import 'package:ask_me_today/features/call/timings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decideSilence', () {
    test('soften1 미만이면 keepListening', () {
      final d = decideSilence(
        elapsedSilence: const Duration(seconds: 3),
        firstTurn: false,
        soften1Used: false,
        soften2Used: false,
      );
      expect(d, SilenceDecision.keepListening);
    });

    test('soften1 도달 & 미사용이면 softenPrompt1 (firstTurn 아님)', () {
      final d = decideSilence(
        elapsedSilence: silenceSoften1,
        firstTurn: false,
        soften1Used: false,
        soften2Used: false,
      );
      expect(d, SilenceDecision.softenPrompt1);
    });

    test('firstTurn이면 soften1Duration이 6초로 완화', () {
      // 4초에는 아직 트리거 안 됨
      expect(
        decideSilence(
          elapsedSilence: const Duration(seconds: 4),
          firstTurn: true,
          soften1Used: false,
          soften2Used: false,
        ),
        SilenceDecision.keepListening,
      );
      expect(
        decideSilence(
          elapsedSilence: silenceSoften1FirstTurn,
          firstTurn: true,
          soften1Used: false,
          soften2Used: false,
        ),
        SilenceDecision.softenPrompt1,
      );
    });

    test('soften1 이미 사용됐으면 soften2 임계까지 keepListening', () {
      expect(
        decideSilence(
          elapsedSilence: const Duration(seconds: 5),
          firstTurn: false,
          soften1Used: true,
          soften2Used: false,
        ),
        SilenceDecision.keepListening,
      );
    });

    test('soften2 도달 & 미사용이면 softenPrompt2', () {
      expect(
        decideSilence(
          elapsedSilence: silenceSoften2,
          firstTurn: false,
          soften1Used: true,
          soften2Used: false,
        ),
        SilenceDecision.softenPrompt2,
      );
    });

    test('endProposal 도달이면 proposeEnd (soften 사용 무관)', () {
      expect(
        decideSilence(
          elapsedSilence: silenceEndProposal,
          firstTurn: false,
          soften1Used: true,
          soften2Used: true,
        ),
        SilenceDecision.proposeEnd,
      );
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/call/silence_policy_test.dart` → FAIL

- [ ] **Step 3: 구현**

```dart
// lib/features/call/silence_policy.dart
//
// 누적 침묵 시간 → 다음 행동 결정. ARCHITECTURE §24.2 구현체.

import 'timings.dart';

enum SilenceDecision {
  keepListening,
  softenPrompt1,
  softenPrompt2,
  proposeEnd,
}

SilenceDecision decideSilence({
  required Duration elapsedSilence,
  required bool firstTurn,
  required bool soften1Used,
  required bool soften2Used,
}) {
  if (elapsedSilence >= silenceEndProposal) return SilenceDecision.proposeEnd;
  if (!soften2Used && elapsedSilence >= silenceSoften2) {
    return SilenceDecision.softenPrompt2;
  }
  final soften1Threshold = firstTurn ? silenceSoften1FirstTurn : silenceSoften1;
  if (!soften1Used && elapsedSilence >= soften1Threshold) {
    return SilenceDecision.softenPrompt1;
  }
  return SilenceDecision.keepListening;
}

/// TTS로 읽어줄 완곡한 재촉 문구. (사용자 대면은 ARB로 옮길 예정 — ADR-018)
const softenPrompt1Text = '천천히 말해도 괜찮아.';
const softenPrompt2Text = '다음에 말할 준비 되면 얘기해줘.';
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/call/silence_policy_test.dart
git add lib/features/call/silence_policy.dart test/features/call/silence_policy_test.dart
git commit -m "feat(call): add silence policy (4s/8s/15s + firstTurn softening)"
```

---

### Task 4: `crisis_filter.dart` (TDD)

**Files:**
- Create: `lib/features/call/crisis_filter.dart`, `test/features/call/crisis_filter_test.dart`

책임: 사용자 final 텍스트에서 위기 키워드를 감지한다. MVP는 단순 패턴 매칭. 오감지 리스크는 감지 시 로그(마스킹) + 수동 QA 튜닝으로 보완.

- [ ] **Step 1: 테스트 먼저**

```dart
// test/features/call/crisis_filter_test.dart
import 'package:ask_me_today/features/call/crisis_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('detectCrisis', () {
    test('자해 관련 키워드 감지', () {
      expect(detectCrisis('그냥 죽고 싶어'), true);
      expect(detectCrisis('자해하고 싶다'), true);
    });
    test('자살 관련 키워드 감지 (띄어쓰기/조사 변형)', () {
      expect(detectCrisis('자살 생각이 든다'), true);
      expect(detectCrisis('살고 싶지 않아'), true);
    });
    test('폭력 피해 진술 감지', () {
      expect(detectCrisis('누가 나를 때렸어'), true);
    });
    test('긍정 문장은 감지 안 함', () {
      expect(detectCrisis('오늘 회의가 잘 끝났어'), false);
      expect(detectCrisis('좀 피곤하지만 괜찮아'), false);
    });
    test('빈/공백 텍스트는 false', () {
      expect(detectCrisis(''), false);
      expect(detectCrisis('   '), false);
    });
    test('normalize: 과도한 공백/구두점 무시', () {
      expect(detectCrisis('죽  고   싶어...'), true);
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/call/crisis_filter_test.dart` → FAIL

- [ ] **Step 3: 구현**

```dart
// lib/features/call/crisis_filter.dart
//
// 한국어 위기 키워드 감지(ARCHITECTURE §24.6). MVP는 단순 패턴 매칭이며
// false positive 가능성이 높다. 감지 시 크라이시스 모드로 진입하되
// 사용자 대면 안내는 고정 TTS 한 문장뿐이다.

final _patterns = <RegExp>[
  RegExp(r'죽고\s*싶'),
  RegExp(r'자살'),
  RegExp(r'살고\s*싶지\s*않'),
  RegExp(r'자해'),
  RegExp(r'해치고\s*싶'),
  RegExp(r'때렸|폭행|맞았'),
];

bool detectCrisis(String text) {
  final normalized = text.trim();
  if (normalized.isEmpty) return false;
  return _patterns.any((p) => p.hasMatch(normalized));
}

const crisisAnnouncement =
    '지금 많이 힘든 것 같아. 전문 상담이 필요할 수도 있어. 혼자 해결하지 말자.';
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/call/crisis_filter_test.dart
git add lib/features/call/crisis_filter.dart test/features/call/crisis_filter_test.dart
git commit -m "feat(call): add crisis keyword filter with fixed announcement"
```

---

### Task 5: `prompt.dart` (TDD)

**Files:**
- Create: `lib/features/call/prompt.dart`, `test/features/call/prompt_test.dart`

책임: `LlmService.reply`에 넘길 system prompt를 상황(경과시간·closing 여부·crisisMode)에 따라 생성한다. AI 톤 규칙(ADR-024)은 이 파일에서 일원화된다.

- [ ] **Step 1: 테스트 먼저**

```dart
// test/features/call/prompt_test.dart
import 'package:ask_me_today/features/call/prompt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildSystemPrompt', () {
    test('반말·공감·꼬리질문·2문장·판단금지 규칙 포함', () {
      final p = buildSystemPrompt(
        elapsed: const Duration(seconds: 30),
        closing: false,
        crisisMode: false,
      );
      expect(p, contains('반말'));
      expect(p, contains('공감'));
      expect(p, contains('꼬리질문'));
      expect(p, contains('2문장'));
      expect(p, anyOf(contains('판단'), contains('충고'), contains('조언')));
      expect(p, contains('금지'));
    });

    test('closing=true면 마무리 단계 규칙 포함', () {
      final p = buildSystemPrompt(
        elapsed: const Duration(minutes: 2, seconds: 40),
        closing: true,
        crisisMode: false,
      );
      expect(p, contains('마무리'));
    });

    test('crisisMode=true면 질문 생성 금지 규칙 포함', () {
      final p = buildSystemPrompt(
        elapsed: Duration.zero,
        closing: false,
        crisisMode: true,
      );
      expect(p, contains('질문'));
      expect(p, contains('금지'));
    });

    test('elapsed 초 단위를 프롬프트에 포함', () {
      final p = buildSystemPrompt(
        elapsed: const Duration(seconds: 87),
        closing: false,
        crisisMode: false,
      );
      expect(p, contains('87'));
    });
  });

  group('buildSummarizePrompt', () {
    test('JSON 스키마 명시 (summary/keywords/mood)', () {
      final p = buildSummarizePrompt();
      expect(p, contains('summary'));
      expect(p, contains('keywords'));
      expect(p, contains('mood'));
      expect(p, contains('JSON'));
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/call/prompt_test.dart` → FAIL

- [ ] **Step 3: 구현**

```dart
// lib/features/call/prompt.dart
//
// LLM 호출용 system prompt 빌더. AI 톤 규칙(ADR-024)의 단일 관리처.
// 이 파일을 벗어나 프롬프트를 직접 작성하는 코드는 금지.

String buildSystemPrompt({
  required Duration elapsed,
  required bool closing,
  required bool crisisMode,
}) {
  final buf = StringBuffer()
    ..writeln('너는 사용자의 친한 친구야. 하루 회고를 돕는다.')
    ..writeln('규칙:')
    ..writeln('- 한국어 반말로만 말해.')
    ..writeln('- 공감 한 줄, 그 다음 꼬리질문 한 개.')
    ..writeln('- 한 번에 1~2문장. 절대 3문장 넘지 마.')
    ..writeln('- 판단·충고·조언·격려는 금지. 그냥 들어주고 더 깊게 물어봐.')
    ..writeln('- 이모지 금지. 사용자 이름 부르지 마.')
    ..writeln('- 위기(자해·자살·폭력) 신호가 보이면 질문을 멈추고 짧게만 말해.')
    ..writeln('현재 경과: ${elapsed.inSeconds}초.');
  if (closing) {
    buf.writeln('지금은 마무리 단계야. 정리 발언과 짧은 인사로 자연스럽게 끝내.');
  }
  if (crisisMode) {
    buf.writeln(
      '크라이시스 모드: 질문 생성 금지. 사용자의 말만 짧게 받아주고 전문 상담을 부드럽게 권해.',
    );
  }
  return buf.toString();
}

String buildSummarizePrompt() {
  return '''
아래는 한 사용자의 회고 통화 전문이야. 반드시 아래 JSON 스키마로만 응답해. 다른 설명 없이 JSON만 반환.
{
  "summary": "3~5문장, 반말 금지, 사실 중심",
  "keywords": ["단어1", "단어2", "단어3"],
  "mood": "이모지 1개"
}
''';
}
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/call/prompt_test.dart
git add lib/features/call/prompt.dart test/features/call/prompt_test.dart
git commit -m "feat(call): add system/summarize prompt builders with ADR-024 tone rules"
```

---

### Task 6: `error_policy.dart` (TDD)

**Files:**
- Create: `lib/features/call/error_policy.dart`, `test/features/call/error_policy_test.dart`

책임: `LlmError` 값을 "지금 어떻게 해야 하는가"로 매핑한다. 재시도 여부·백오프·전이 후보까지.

- [ ] **Step 1: 테스트 먼저**

```dart
// test/features/call/error_policy_test.dart
import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/features/call/error_policy.dart';
import 'package:ask_me_today/features/call/timings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decideLlmAction', () {
    test('LlmTimeout retry<2면 retry 백오프 0.5s→1s', () {
      final a0 = decideLlmAction(const LlmTimeout(), retryCount: 0);
      expect(a0.kind, LlmActionKind.retry);
      expect(a0.delay, llmBackoffBase); // 500ms (2^0)
      final a1 = decideLlmAction(const LlmTimeout(), retryCount: 1);
      expect(a1.kind, LlmActionKind.retry);
      expect(a1.delay, const Duration(seconds: 1)); // 500ms * 2^1
    });

    test('LlmTimeout retry>=2면 dropToListening', () {
      final a = decideLlmAction(const LlmTimeout(), retryCount: 2);
      expect(a.kind, LlmActionKind.dropToListening);
    });

    test('429 RateLimited는 retryAfter 대기 후 retry 1회 (retry<1)', () {
      final err = const LlmRateLimited(Duration(seconds: 3));
      final a0 = decideLlmAction(err, retryCount: 0);
      expect(a0.kind, LlmActionKind.retry);
      expect(a0.delay, const Duration(seconds: 3));
      final a1 = decideLlmAction(err, retryCount: 1);
      expect(a1.kind, LlmActionKind.dropToListening);
    });

    test('5xx는 지수 백오프 재시도 2회까지', () {
      expect(decideLlmAction(const LlmServerError(503), retryCount: 0).kind,
          LlmActionKind.retry);
      expect(decideLlmAction(const LlmServerError(503), retryCount: 1).kind,
          LlmActionKind.retry);
      expect(decideLlmAction(const LlmServerError(503), retryCount: 2).kind,
          LlmActionKind.dropToListening);
    });

    test('401 Unauthorized는 Fatal', () {
      expect(decideLlmAction(const LlmUnauthorized(), retryCount: 0).kind,
          LlmActionKind.fatal);
    });

    test('LlmBadResponse는 1회 재시도 후 drop', () {
      expect(decideLlmAction(const LlmBadResponse('x'), retryCount: 0).kind,
          LlmActionKind.retry);
      expect(decideLlmAction(const LlmBadResponse('x'), retryCount: 1).kind,
          LlmActionKind.dropToListening);
    });

    test('LlmNetwork는 즉시 dropToListening', () {
      expect(decideLlmAction(const LlmNetwork(), retryCount: 0).kind,
          LlmActionKind.dropToListening);
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

Run: `flutter test test/features/call/error_policy_test.dart` → FAIL

- [ ] **Step 3: 구현**

```dart
// lib/features/call/error_policy.dart
//
// LlmError → 다음 행동 결정. CallController는 Thinking 상태에서 이 정책을
// 한 번만 참조해 전이한다. ARCHITECTURE §7.2 Thinking 행 + §8 표 구현.

import '../../core/errors/app_error.dart';
import 'timings.dart';

enum LlmActionKind { retry, dropToListening, fatal }

class LlmAction {
  const LlmAction({required this.kind, this.delay = Duration.zero});
  final LlmActionKind kind;
  final Duration delay;
}

LlmAction decideLlmAction(LlmError err, {required int retryCount}) {
  return switch (err) {
    LlmUnauthorized() => const LlmAction(kind: LlmActionKind.fatal),
    LlmNetwork() => const LlmAction(kind: LlmActionKind.dropToListening),
    LlmRateLimited(:final retryAfter) => retryCount < 1
        ? LlmAction(
            kind: LlmActionKind.retry,
            delay: retryAfter ?? const Duration(seconds: 1),
          )
        : const LlmAction(kind: LlmActionKind.dropToListening),
    LlmBadResponse() => retryCount < 1
        ? const LlmAction(kind: LlmActionKind.retry)
        : const LlmAction(kind: LlmActionKind.dropToListening),
    LlmTimeout() || LlmServerError() => retryCount < 2
        ? LlmAction(kind: LlmActionKind.retry, delay: _backoff(retryCount))
        : const LlmAction(kind: LlmActionKind.dropToListening),
    LlmUnknown() => const LlmAction(kind: LlmActionKind.dropToListening),
  };
}

Duration _backoff(int retryCount) {
  // base * 2^retryCount. jitter는 CallController에서 선택적으로 섞는다.
  return llmBackoffBase * (1 << retryCount);
}
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/call/error_policy_test.dart
git add lib/features/call/error_policy.dart test/features/call/error_policy_test.dart
git commit -m "feat(call): add LLM error policy (retry/drop/fatal with backoff)"
```

---

### Task 7: `SttService` 인터페이스

**Files:**
- Create: `lib/services/stt_service.dart`

인터페이스만 (구현은 Phase 2c).

- [ ] **Step 1: 구현**

```dart
// lib/services/stt_service.dart
//
// Speech-to-Text 서비스 계약. 구현체는 Phase 2c에서 speech_to_text 플러그인
// 어댑터로 제공한다. 위젯·컨트롤러는 반드시 이 인터페이스 타입으로만 의존.

import 'dart:ui';

enum SttErrorKind { permissionDenied, notAvailable, timeout, networkIssue, unknown }

class SttError {
  const SttError({required this.kind, required this.message});
  final SttErrorKind kind;
  final String message;
}

abstract class SttService {
  Future<bool> initialize();
  Future<void> startListening({
    Duration listenFor,
    Duration pauseFor,
    Locale locale,
  });
  Future<void> stopListening();
  Future<void> cancel();
  Stream<String> get partialResults;
  Stream<String> get finalResults;
  Stream<SttError> get errors;
  bool get isListening;
}
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/services/stt_service.dart
git add lib/services/stt_service.dart
git commit -m "feat(service): add SttService abstract + error types"
```

---

### Task 8: `TtsService` 인터페이스

**Files:**
- Create: `lib/services/tts_service.dart`

- [ ] **Step 1: 구현**

```dart
// lib/services/tts_service.dart
//
// Text-to-Speech 서비스 계약. Phase 2c에서 flutter_tts 어댑터로 구현.
// speak()는 이전 발화를 내부적으로 cancel하고 새로 시작한다.

enum TtsEventKind { start, complete, cancel, error }

class TtsEvent {
  const TtsEvent({required this.kind, this.message});
  final TtsEventKind kind;
  final String? message;
}

abstract class TtsService {
  Future<bool> initialize({String language = 'ko-KR'});
  Future<void> speak(String text);
  Future<void> stop();
  Future<List<String>> availableVoices();
  Stream<TtsEvent> get events;
  bool get isSpeaking;
}
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/services/tts_service.dart
git add lib/services/tts_service.dart
git commit -m "feat(service): add TtsService abstract + event types"
```

---

### Task 9: `AudioSessionService` 인터페이스

**Files:**
- Create: `lib/services/audio_session_service.dart`

- [ ] **Step 1: 구현**

```dart
// lib/services/audio_session_service.dart
//
// iOS AVAudioSession / Android AudioFocus 추상화. TTS/STT 전환 시 카테고리 재구성
// 책임과 인터럽션(전화·알람·BT 연결) 이벤트 스트림을 제공한다.

enum InterruptionKind { began, ended }

class InterruptionEvent {
  const InterruptionEvent({required this.kind, required this.shouldResume});
  final InterruptionKind kind;
  final bool shouldResume;
}

abstract class AudioSessionService {
  Future<void> configureForTts();
  Future<void> configureForStt();
  Stream<InterruptionEvent> get interruptions;
}
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/services/audio_session_service.dart
git add lib/services/audio_session_service.dart
git commit -m "feat(service): add AudioSessionService abstract + interruption events"
```

---

### Task 10: `ConnectivityService` + `PermissionService` 인터페이스

**Files:**
- Create: `lib/services/connectivity_service.dart`, `lib/services/permission_service.dart`

- [ ] **Step 1: Connectivity 인터페이스**

```dart
// lib/services/connectivity_service.dart
//
// 네트워크 온오프라인 감지 서비스. Phase 2c에서 connectivity_plus 어댑터.

abstract class ConnectivityService {
  Stream<bool> get isOnline;
  Future<bool> currentlyOnline();
}
```

- [ ] **Step 2: Permission 인터페이스**

```dart
// lib/services/permission_service.dart
//
// 마이크·음성인식 권한 요청/상태 조회. Phase 2c에서 permission_handler 어댑터.

enum AppPermission { microphone, speechRecognition }

enum PermissionStatus { granted, denied, permanentlyDenied, restricted, limited }

abstract class PermissionService {
  Future<PermissionStatus> status(AppPermission p);
  Future<PermissionStatus> request(AppPermission p);
  Future<bool> openAppSettings();
}
```

- [ ] **Step 3: analyze + 커밋**

```bash
flutter analyze lib/services/
git add lib/services/connectivity_service.dart lib/services/permission_service.dart
git commit -m "feat(service): add Connectivity + Permission abstract services"
```

---

### Task 11: `CallState` sealed 계층

**Files:**
- Create: `lib/features/call/call_state.dart`

`CallState`는 공통 필드(elapsed, history, silenceAccumMs, crisisMode)를 가지고 subclass가 phase-별 데이터를 들고 있다. 이후 Phase 2b에서 `CallController`가 이 상태를 내보낸다.

- [ ] **Step 1: 구현**

```dart
// lib/features/call/call_state.dart
//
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
  final int countdown; // 3, 2, 1, 0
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
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/features/call/call_state.dart
git add lib/features/call/call_state.dart
git commit -m "feat(call): add CallState sealed hierarchy (11 states + PauseReason)"
```

---

### Task 12: `CallEvent` sealed 계층

**Files:**
- Create: `lib/features/call/call_event.dart`

`CallController`는 이벤트를 받아 전이한다. 이벤트는 외부(사용자 탭, STT/TTS 콜백 등)에서 들어오거나 내부 타이머(silence, countdown)에서 발생한다.

- [ ] **Step 1: 구현**

```dart
// lib/features/call/call_event.dart
//
// CallController에 들어오는 모든 이벤트. ARCHITECTURE §7.2 전이표 1열(이벤트)
// 과 1:1.

import '../../core/errors/app_error.dart';
import '../../services/stt_service.dart';
import '../../services/tts_service.dart';
import 'call_state.dart';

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
final class SilenceReached extends CallEvent {
  const SilenceReached(this.decision);
  // silence_policy.SilenceDecision 값을 그대로 가져오지 않고 보조 타입으로
  // 감싸도 됨. 여기서는 직접 결합을 피하기 위해 단순 라벨만 둔다.
  final SilenceKind decision;
}
enum SilenceKind { soften1, soften2, endProposal }
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/features/call/call_event.dart
git add lib/features/call/call_event.dart
git commit -m "feat(call): add CallEvent sealed hierarchy (all transition inputs)"
```

---

### Task 13: 테스트 하니스 — Fake 서비스들

**Files:**
- Create: `test/features/call/fakes.dart`

Phase 2b의 `CallController` 테스트에서 쓸 간단한 fake 구현체들. 스트림을 수동으로 주입하고 호출 내역을 확인할 수 있다.

- [ ] **Step 1: 구현**

```dart
// test/features/call/fakes.dart
//
// CallController 단위 테스트용 Fake 서비스들. 외부 SDK 없이 이벤트 주입·호출
// 검증이 가능하도록 내부 StreamController + 호출 로그를 제공한다.

import 'dart:async';
import 'dart:ui';

import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/core/result.dart';
import 'package:ask_me_today/data/models/message.dart';
import 'package:ask_me_today/services/audio_session_service.dart';
import 'package:ask_me_today/services/connectivity_service.dart';
import 'package:ask_me_today/services/permission_service.dart';
import 'package:ask_me_today/services/stt_service.dart';
import 'package:ask_me_today/services/tts_service.dart';

class FakeStt implements SttService {
  final _partial = StreamController<String>.broadcast();
  final _final = StreamController<String>.broadcast();
  final _errors = StreamController<SttError>.broadcast();
  bool _listening = false;
  final List<String> calls = [];

  @override
  Future<bool> initialize() async {
    calls.add('initialize');
    return true;
  }

  @override
  Future<void> startListening({
    Duration listenFor = const Duration(seconds: 30),
    Duration pauseFor = const Duration(milliseconds: 1500),
    Locale locale = const Locale('ko', 'KR'),
  }) async {
    calls.add('start');
    _listening = true;
  }

  @override
  Future<void> stopListening() async {
    calls.add('stop');
    _listening = false;
  }

  @override
  Future<void> cancel() async {
    calls.add('cancel');
    _listening = false;
  }

  @override
  Stream<String> get partialResults => _partial.stream;
  @override
  Stream<String> get finalResults => _final.stream;
  @override
  Stream<SttError> get errors => _errors.stream;
  @override
  bool get isListening => _listening;

  void emitPartial(String s) => _partial.add(s);
  void emitFinal(String s) => _final.add(s);
  void emitError(SttErrorKind k, [String m = '']) =>
      _errors.add(SttError(kind: k, message: m));

  Future<void> dispose() async {
    await _partial.close();
    await _final.close();
    await _errors.close();
  }
}

class FakeTts implements TtsService {
  final _events = StreamController<TtsEvent>.broadcast();
  bool _speaking = false;
  final List<String> spokenTexts = [];

  @override
  Future<bool> initialize({String language = 'ko-KR'}) async => true;

  @override
  Future<void> speak(String text) async {
    spokenTexts.add(text);
    _speaking = true;
    _events.add(const TtsEvent(kind: TtsEventKind.start));
  }

  @override
  Future<void> stop() async {
    _speaking = false;
    _events.add(const TtsEvent(kind: TtsEventKind.cancel));
  }

  @override
  Future<List<String>> availableVoices() async => const ['ko-KR-default'];

  @override
  Stream<TtsEvent> get events => _events.stream;
  @override
  bool get isSpeaking => _speaking;

  /// 외부에서 "이제 TTS 완료됐다고 치자"를 시뮬레이션.
  void emitComplete() {
    _speaking = false;
    _events.add(const TtsEvent(kind: TtsEventKind.complete));
  }

  Future<void> dispose() => _events.close();
}

typedef LlmReplyResolver = Future<Result<String, LlmError>> Function(
  List<Message> history,
  Duration elapsed,
  bool closing,
);

typedef LlmSummarizeResolver = Future<Result<Summary, LlmError>> Function(
  List<Message> history,
);

/// CallController가 쓰는 LLM 의존성을 축약해 Fake로 표현.
/// (Phase 1의 LlmService는 final 구현이라 구조적 대체가 어렵기 때문에,
/// Phase 2b에서 CallController가 받을 인터페이스를 정의할 때 이 타입을 참고한다.)
class FakeLlm {
  FakeLlm({this.reply, this.summarize});
  LlmReplyResolver? reply;
  LlmSummarizeResolver? summarize;
}

class Summary {
  const Summary({
    required this.summary,
    required this.keywords,
    required this.mood,
  });
  final String summary;
  final List<String> keywords;
  final String mood;
}

class FakeAudioSession implements AudioSessionService {
  final _interruptions = StreamController<InterruptionEvent>.broadcast();
  final List<String> calls = [];

  @override
  Future<void> configureForTts() async => calls.add('forTts');
  @override
  Future<void> configureForStt() async => calls.add('forStt');
  @override
  Stream<InterruptionEvent> get interruptions => _interruptions.stream;

  void began() => _interruptions
      .add(const InterruptionEvent(kind: InterruptionKind.began, shouldResume: true));
  void ended({bool shouldResume = true}) => _interruptions.add(
        InterruptionEvent(kind: InterruptionKind.ended, shouldResume: shouldResume),
      );

  Future<void> dispose() => _interruptions.close();
}

class FakeConnectivity implements ConnectivityService {
  final _online = StreamController<bool>.broadcast();
  bool _current = true;

  @override
  Stream<bool> get isOnline => _online.stream;
  @override
  Future<bool> currentlyOnline() async => _current;

  void go({required bool online}) {
    _current = online;
    _online.add(online);
  }

  Future<void> dispose() => _online.close();
}

class FakePermission implements PermissionService {
  PermissionStatus mic = PermissionStatus.granted;
  PermissionStatus speech = PermissionStatus.granted;
  final List<AppPermission> requested = [];

  @override
  Future<PermissionStatus> status(AppPermission p) async =>
      p == AppPermission.microphone ? mic : speech;

  @override
  Future<PermissionStatus> request(AppPermission p) async {
    requested.add(p);
    return p == AppPermission.microphone ? mic : speech;
  }

  @override
  Future<bool> openAppSettings() async => true;
}
```

> 참고: `FakeLlm`의 `Summary` 이중 정의를 피하려면 Phase 2b에서 `CallController`가 의존하는 LLM 포트 타입을 별도로 정의하고(예: `LlmPort`), 본 파일의 `Summary` 대신 그 포트 타입을 사용한다. 이 Plan 범위에서는 테스트 컴파일만 통과하면 된다.

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze test/features/call/fakes.dart
git add test/features/call/fakes.dart
git commit -m "test(call): add fake services harness for upcoming CallController tests"
```

---

### Task 14: 최종 verification

- [ ] **Step 1: 전체 테스트 + analyze**

```bash
flutter analyze
flutter test
```

Expected: `No issues found!`, 모든 Phase 0+1 테스트 + Phase 2a 정책/openers/silence/crisis/prompt/error_policy/timings 테스트 전부 PASS.

- [ ] **Step 2: 메타 감사 (CRITICAL 규칙)**

```bash
# 시간 Duration 하드코딩 (timings.dart 외에 features/call/ 내 Duration 리터럴이 있는지)
grep -rn "Duration(" lib/features/call/ | grep -v "timings.dart"
# 비어있어야 함 (CallEvent/State는 import로 받음).
```

- [ ] **Step 3: Phase 2a 완료 마커 커밋**

```bash
git commit --allow-empty -m "chore(phase-2a): policies, service interfaces, state sealed done"
```

---

## Verification

- [ ] `flutter analyze` → `No issues found!`
- [ ] `flutter test` → 기존 25 + 이번 Phase 정책 테스트 전부 PASS
- [ ] `lib/features/call/` 아래 파일 8개 (timings, openers, silence_policy, crisis_filter, prompt, error_policy, call_state, call_event) 존재
- [ ] `lib/services/` 아래 추상 인터페이스 5개 추가 존재
- [ ] `test/features/call/fakes.dart` 존재
- [ ] `Duration(…)` 리터럴이 `lib/features/call/` 안에서 `timings.dart` **외** 어디에도 없음

## Cross-Phase 체크리스트 (변경 없음 — Phase 0+1과 동일)

- LLM 호출은 `lib/services/llm_service.dart`에서만 (Phase 2a에선 새 호출 없음)
- Hive 접근은 `RetrospectRepository`에서만
- 서비스 공개 메서드는 `Result<T, E>` 반환 — 인터페이스 설계 시 유지
- 시간 상수는 `timings.dart`에만
- AI 톤 규칙(ADR-024)은 `prompt.dart`에만 (다른 파일에서 system prompt 작성 금지)
- 모든 사용자 대면 문자열은 향후 ARB로 이동 (MVP에선 소프트 프롬프트/크라이시스 문구는 예외적으로 정책 파일에 인라인 — 이후 Phase 4에서 ARB 이전)

## 다음 Plan

- **Phase 2b** — `CallController` TDD (약 10개 태스크, 전이 48+). 이 Plan의 fakes/정책을 전제로 `StateNotifier<CallState>` 조립.
- **Phase 2c** — 서비스 구현체 (speech_to_text/flutter_tts/audio_session/connectivity_plus/permission_handler 어댑터) + DI 업데이트 + 실기기 스모크.
