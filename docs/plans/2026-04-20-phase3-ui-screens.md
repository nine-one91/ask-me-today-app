# Phase 3 — UI Screens & UX Glue Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Phase 0~2c에서 만든 토큰·모델·서비스·`CallController`를 실제 UI로 묶는다. 권한 → 홈 → 통화 → 요약 → 상세까지 한 흐름이 동작하고, 라우팅·라이프사이클·코치마크·오프라인·접근성·햅틱 글루까지 코드로 박힌다. 실기 통화 골든 패스는 Phase 4 QA에서 확인하므로 본 Plan은 위젯 테스트 + 시뮬레이터/에뮬레이터 부팅 스모크까지를 책임진다.

**Architecture:**
- `lib/core/router.dart`에서 5개 라우트(`/permission`, `/`, `/call`, `/summary`, `/detail/:id`)를 정의하고 `AskMeTodayApp`이 구독.
- 화면은 `ConsumerWidget`/`ConsumerStatefulWidget`이며 비즈니스는 모두 컨트롤러(Provider) 경유.
- 통화 화면 SSOT은 기존 `CallController`. UI는 `CallState`를 패턴매칭으로 렌더만 한다.
- 사용자 대면 한국어 문구는 전부 `strings_ko.arb` 경유 (ADR-018). 시간 상수는 `timings.dart` 경유 (ADR-030). 강박 문구·AI 슬롭 금지(ADR-024/026, UI_GUIDE §2).
- 코치마크/캡션 항상-표시/마이크로 리워드 카운터 같은 메타 상태는 `app_meta` Hive 박스에 보관, `MetaPrefs` 얇은 래퍼로 접근.

**Tech Stack:** `flutter_riverpod`, `phosphor_flutter`, `intl`, 기존 서비스 어댑터(STT/TTS/Audio/Connectivity/Permission/Wakelock).

---

## Context

Phase 2c 종료 시점:
- `CallController`(`StateNotifier<CallState>`)와 모든 서비스 인터페이스/Impl 구현 완료.
- `app.dart`는 단일 `_BootHome`이 `appTitle` 텍스트만 띄움. 라우터 미구현.
- ARB는 5개 키만 있고 대부분의 UI 카피는 미정의.
- `lib/features/call/` 외 다른 feature 디렉토리(`onboarding/`, `home/`, `summary/`, `detail/`)는 아직 비어 있다.

**이 Plan이 끝나면:**
- 콜드 부팅 → 권한 화면(미허용 시) → 홈 → CTA → 통화 화면(시뮬레이터에서는 dev STT 우회로 부분 동작) → 종료 → 요약 → 저장 → 홈 리스트에 신규 회고 표시 → 상세에서 펼쳐 보기 → 삭제까지 화면 흐름이 굴러간다.
- 위젯 테스트로 헤더 카피 분기, 빈/리스트 상태, 오프라인 배너, 통화 상태별 오브 라벨, 요약 화면 분기(성공/실패), 상세 토글이 검증된다.

**Non-goals:**
- 실제 OpenAI 호출을 통한 end-to-end 통화 골든 패스(실기 필수, Phase 4 QA).
- 인터럽션/백그라운드 실기 검증, BT 라우팅, 마이크 권한 영구 거부 시나리오 — Phase 4.
- 통합 테스트(`integration_test`) 작성 — Phase 5.
- 통화 폐기 다이얼로그(라이프사이클 복귀) UI는 본 Plan에 포함하지만 실기 시나리오 검증은 Phase 4.

---

## File Structure

| 파일 | 책임 |
|------|------|
| `lib/core/l10n/strings_ko.arb` | UI/상태/바텀시트/에러 카피 전부 등록(확장) |
| `lib/core/router.dart` | 5개 라우트 정의 + 부팅 시 권한 분기 |
| `lib/core/lifecycle.dart` | `WidgetsBindingObserver`가 `CallController`로 backgrounded/foregrounded 디스패치 |
| `lib/core/meta_prefs.dart` | `app_meta` 박스 얇은 래퍼(코치마크 seen, 마이크로 리워드 카운터, lastOpener) |
| `lib/core/ux/haptics.dart` | `Haptics.ctaTap()`, `endTap()`, `errorBuzz(daily≤3)` 등 |
| `lib/core/ux/semantics_announcer.dart` | 통화 상태 → `SemanticsService.announce` 매핑 + 150ms debounce |
| `lib/core/ux/coachmark.dart` | 단발성 말풍선 위젯 + `MetaPrefs` 연동 |
| `lib/features/onboarding/permission_screen.dart` | 마이크/STT 권한 안내 + 요청 + 영구거부 시 설정 딥링크 |
| `lib/features/home/home_screen.dart` | 헤더 + CTA + 회고 리스트 |
| `lib/features/home/home_controller.dart` | 헤더 카피 산출(slot+gap), 오프라인 상태, 첫 진입 코치마크, 마이크로 리워드 토스트 트리거 |
| `lib/features/home/widgets/retrospect_tile.dart` | 회고 1건 타일 (날짜 배지 + 요약 + 키워드 + 메타) |
| `lib/features/home/widgets/empty_state.dart` | 빈 일러스트 + 카피 |
| `lib/features/home/widgets/offline_banner.dart` | CTA 아래 14sp 배너 |
| `lib/features/call/call_screen.dart` | `CallState` 패턴매칭 렌더 + PopScope + 시맨틱 알림 + 라이프사이클 훅 |
| `lib/features/call/widgets/wave_orb.dart` | 상태별 펄스/볼륨/점3 애니메이션 |
| `lib/features/call/widgets/status_label.dart` | 오브 내부/하단 상태 텍스트 |
| `lib/features/call/widgets/captions.dart` | partial/final 자막 (40dp 고정) |
| `lib/features/call/widgets/end_button.dart` | 빨강 원형 72×72 + `Haptics.endTap()` |
| `lib/features/call/widgets/countdown_orb.dart` | 3·2·1 카운트다운 오브 + 좌상단 취소 |
| `lib/features/call/widgets/end_confirm_sheet.dart` | <30s 종료 확인 바텀시트 |
| `lib/features/call/widgets/silence_end_sheet.dart` | 15s 침묵 종료 제안 (ConfirmingEnd from silence) |
| `lib/features/call/widgets/interruption_dialog.dart` | Paused(interruption/backgrounded) 복귀 시 다이얼로그 |
| `lib/features/summary/summary_screen.dart` | 이모지·요약·키워드·저장/버리기 |
| `lib/features/summary/summary_controller.dart` | 저장/버리기 액션 + 마이크로 리워드 트리거 |
| `lib/features/detail/detail_screen.dart` | 요약 블록 + 원문 토글 + 삭제 |
| `lib/app.dart` | `MaterialApp.router` 또는 `home: AppRoot()`로 부팅 라우팅 |
| `lib/core/di.dart` | `metaPrefsProvider`, `homeControllerProvider`, `callControllerProvider`, `summaryControllerProvider` 추가 |

> CallController는 이미 존재하므로 Plan에서는 **Provider만 추가**. 기존 시그니처는 그대로 사용.

---

## Tasks

### Task 1: ARB 카피 확장 + 코드젠

**Files:**
- Modify: `lib/core/l10n/strings_ko.arb`

- [ ] **Step 1: ARB에 키 일괄 추가**

기존 5개 키 유지, 아래 키들을 추가한다. 모든 문구는 UI_GUIDE §13(톤·보이스), §14(UX 컴포넌트), CLAUDE.md ADR-024/026 규칙(반말 AI 발화 / 강박 유도 금지) 준수.

```json
{
  "@@locale": "ko",
  "appTitle": "하루 회고",
  "@appTitle": { "description": "앱 표시명" },

  "homeEmptyTitle": "아직 회고가 없어요",
  "homeEmptySubtitle": "오늘을 시작해볼까?",
  "homeCtaPrimary": "오늘 통화하기",
  "homeCtaHint": "조용한 곳에서 편하게 말해봐",
  "homePastSection": "지난 기록",
  "homeOfflineBanner": "오프라인이야. 연결되면 다시 시작할 수 있어.",
  "homeFirstSavedBannerTitle": "첫 회고가 저장됐어.",
  "homeFirstSavedBannerBody": "언제든 다시 볼 수 있어.",

  "homeHeaderMorning": "좋은 아침.",
  "homeSubMorning": "오늘 시작은 어때?",
  "homeHeaderDay": "중간 점검.",
  "homeSubDay": "오늘 지금까지 어땠어?",
  "homeHeaderEvening": "저녁이야.",
  "homeSubEvening": "오늘 어땠어?",
  "homeHeaderNight": "오늘도 수고했어.",
  "homeSubNight": "1분만 말해봐, 하루가 정리돼.",
  "homeHeaderReturn3d": "오랜만이야.",
  "homeSubReturn3d": "오늘은 어땠어? 짧게 1분도 괜찮아.",
  "homeHeaderReturn7d": "다시 찾아줘서 고마워.",
  "homeSubReturn7d": "오늘은 어땠어?",

  "homeCoachmark": "여기를 눌러 1분만 말해봐",

  "permissionTitle": "마이크와 음성 인식 권한이 필요해요",
  "permissionBody": "음성 회고를 위해서야. 기기 안에만 저장돼.",
  "permissionAllow": "허용하기",
  "permissionRevisitBody": "권한을 허용하면 대화를 시작할 수 있어요.",
  "permissionOpenSettings": "설정 열기",

  "callStatusStarting": "곧 시작할게",
  "callStatusAiSpeaking": "말하는 중",
  "callStatusListeningFirst": "편하게 말해",
  "callStatusListening": "듣고 있어",
  "callStatusListening4s": "편하게 말해, 기다릴게",
  "callStatusListening8s": "준비되면 얘기해줘",
  "callStatusThinking": "생각 중",
  "callStatusThinkingLong": "잠깐만…",
  "callStatusPausedInterruption": "일시정지",
  "callStatusPausedBackground": "돌아오면 이어가자",
  "callStatusPausedCrisis": "지금은 듣고 있을게",
  "callStatusClosing": "마무리 중",
  "callStatusSummarizing": "오늘을 정리하는 중",

  "callCountdownCaption": "잠깐만, 시작할 준비 중이야",
  "callCountdownCancel": "취소",
  "callWeakConnection": "약한 연결",
  "callCoachmark": "AI가 말을 끝내면 네 차례야",
  "callEndA11y": "통화 종료",

  "endConfirmTitle": "벌써 끝낼래?",
  "endConfirmBody": "지금 끝내면 기록으로 남지 않아.",
  "endConfirmContinue": "계속 말하기",
  "endConfirmStop": "그만하기",

  "silenceEndTitle": "오늘은 이쯤 할까?",
  "silenceEndBody": "지금까지 한 얘기는 저장할게.",
  "silenceEndContinue": "더 얘기하기",
  "silenceEndStop": "여기까지",

  "interruptionTitle": "잠깐 멈췄었어.",
  "interruptionBody": "어떻게 할까?",
  "interruptionResume": "이어가기",
  "interruptionSaveSoFar": "지금까지 저장",
  "interruptionDiscard": "버리기",

  "summaryTitle": "오늘의 회고",
  "summarySave": "저장",
  "summaryDiscard": "버리기",
  "summaryFailedTitle": "요약을 만들지 못했어요.",
  "summaryFailedBody": "원문만 저장할 수 있어요.",
  "summarySaveRawOnly": "원문만 저장",
  "summaryLoadingP1": "오늘을 정리하고 있어…",
  "summaryLoadingP2": "키워드를 고르는 중…",
  "summaryLoadingP3": "거의 다 됐어…",

  "rewardDefault": "잘 들었어요.",
  "rewardDay2": "오늘도 고마워.",
  "rewardDay3": "3일째 같이 있네. 고마워.",
  "rewardReturning": "다시 와줘서 반가워.",

  "detailRawToggleShow": "대화 원문 보기",
  "detailRawToggleHide": "원문 접기",
  "detailDeleteMenu": "삭제",
  "detailDeleteDialogTitle": "이 회고를 삭제할까요?",
  "detailDeleteDialogBody": "되돌릴 수 없어요.",
  "detailDeleteCancel": "취소",
  "detailDeleteConfirm": "삭제하기",
  "detailDeletedToast": "삭제했어",

  "toastNetworkUnstable": "연결이 불안정해요. 다시 시도할게요.",
  "toastSaveFailed": "저장 공간이 부족해요.",
  "toastRetry": "다시 시도",
  "toastSaved": "저장됐어요.",

  "a11yAnnounceStarting": "3초 뒤 시작해요",
  "a11yAnnounceAiSpeaking": "AI가 말하고 있어요",
  "a11yAnnounceListening": "말할 차례예요",
  "a11yAnnounceThinking": "생각 중이에요",
  "a11yAnnouncePaused": "일시정지됐어요",
  "a11yAnnounceConfirmingEnd": "종료할지 묻고 있어요",
  "a11yAnnounceSummarizing": "오늘을 정리 중이에요"
}
```

설명 어노테이션(`"@..."`)은 핵심 키만 유지하면 충분(생략 가능). intl이 keys만으로도 잘 동작.

- [ ] **Step 2: 코드젠 + analyze**

```bash
flutter pub get
flutter gen-l10n
flutter analyze lib/core/l10n
```

Expected: `lib/core/l10n/generated/app_localizations.dart`에 위 키 전부에 대한 getter가 생성되고 analyze 0 issues.

- [ ] **Step 3: 커밋**

```bash
git add lib/core/l10n/strings_ko.arb lib/core/l10n/generated
git commit -m "feat(l10n): add Phase 3 UI/status/sheet/a11y copies"
```

---

### Task 2: `MetaPrefs` 래퍼 + Hive `app_meta` 박스 키 정의

**Files:**
- Create: `lib/core/meta_prefs.dart`
- Modify: `lib/data/hive_boxes.dart` (필요 시 키 상수만 보강)
- Create: `test/core/meta_prefs_test.dart`

`app_meta` 박스에 저장될 키를 한 군데 모은다.

- [ ] **Step 1: 실패 테스트 작성**

```dart
// test/core/meta_prefs_test.dart
//
// MetaPrefs는 코치마크 seen 집합, 마이크로 리워드 마지막 노출일, lastOpener,
// 캡션 항상-표시 플래그, errorBuzz 일일 카운터를 다룬다.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:ask_me_today/core/meta_prefs.dart';
import 'package:ask_me_today/data/hive_boxes.dart';

void main() {
  late Directory tempDir;
  late MetaPrefs prefs;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meta_prefs_test');
    Hive.init(tempDir.path);
    final box = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    prefs = MetaPrefs(box);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test('coachmark seen은 두 번 호출해도 한 번만 markSeen된다', () async {
    expect(prefs.hasSeenCoachmark('home_cta'), isFalse);
    await prefs.markCoachmarkSeen('home_cta');
    expect(prefs.hasSeenCoachmark('home_cta'), isTrue);
    await prefs.markCoachmarkSeen('home_cta');
    expect(prefs.hasSeenCoachmark('home_cta'), isTrue);
  });

  test('lastOpener는 setOpener 후 동일 값 반환', () async {
    expect(prefs.lastOpener, isNull);
    await prefs.setLastOpener('오늘 어땠어?');
    expect(prefs.lastOpener, '오늘 어땠어?');
  });

  test('errorBuzz 카운터는 같은 날 3을 넘지 않는다', () async {
    final now = DateTime(2026, 4, 20, 21);
    expect(prefs.canBuzzError(now), isTrue);
    await prefs.recordErrorBuzz(now);
    await prefs.recordErrorBuzz(now);
    await prefs.recordErrorBuzz(now);
    expect(prefs.canBuzzError(now), isFalse);

    final tomorrow = DateTime(2026, 4, 21, 9);
    expect(prefs.canBuzzError(tomorrow), isTrue);
  });
}
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/core/meta_prefs_test.dart
```

Expected: 컴파일 실패(`MetaPrefs` 미정의).

- [ ] **Step 3: 구현**

```dart
// lib/core/meta_prefs.dart
//
// app_meta 박스에 보관되는 UI 메타 상태(코치마크, 리워드, 마지막 오프닝 질문 등)
// 단일 접근점. 위젯/컨트롤러는 Hive를 직접 만지지 않는다.

import 'package:hive/hive.dart';

class MetaPrefs {
  MetaPrefs(this._box);
  final Box<dynamic> _box;

  static const _kCoachmarks = 'coachmarks';
  static const _kLastOpener = 'lastOpener';
  static const _kCaptionsAlwaysOn = 'captionsAlwaysOn';
  static const _kRewardLastShown = 'rewardLastShown';
  static const _kErrorBuzzCounter = 'errorBuzzCounter'; // {date: 'YYYY-MM-DD', count: int}

  Set<String> get _coachmarks {
    final raw = _box.get(_kCoachmarks);
    if (raw is List) return raw.cast<String>().toSet();
    return <String>{};
  }

  bool hasSeenCoachmark(String key) => _coachmarks.contains(key);

  Future<void> markCoachmarkSeen(String key) async {
    final next = _coachmarks..add(key);
    await _box.put(_kCoachmarks, next.toList());
  }

  String? get lastOpener => _box.get(_kLastOpener) as String?;
  Future<void> setLastOpener(String value) =>
      _box.put(_kLastOpener, value);

  bool get captionsAlwaysOn =>
      (_box.get(_kCaptionsAlwaysOn) as bool?) ?? false;
  Future<void> setCaptionsAlwaysOn(bool value) =>
      _box.put(_kCaptionsAlwaysOn, value);

  DateTime? get rewardLastShown {
    final raw = _box.get(_kRewardLastShown);
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  Future<void> setRewardLastShown(DateTime when) =>
      _box.put(_kRewardLastShown, when.toIso8601String());

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool canBuzzError(DateTime now) {
    final raw = _box.get(_kErrorBuzzCounter);
    if (raw is! Map) return true;
    final date = raw['date'] as String?;
    final count = (raw['count'] as int?) ?? 0;
    if (date != _ymd(now)) return true;
    return count < 3;
  }

  Future<void> recordErrorBuzz(DateTime now) async {
    final raw = _box.get(_kErrorBuzzCounter);
    final ymd = _ymd(now);
    int count = 0;
    if (raw is Map && raw['date'] == ymd) {
      count = (raw['count'] as int?) ?? 0;
    }
    await _box.put(_kErrorBuzzCounter, {'date': ymd, 'count': count + 1});
  }
}
```

`HiveBoxes.appMeta` 상수가 이미 있는지 확인 — 없으면 `lib/data/hive_boxes.dart`에 `static const appMeta = 'app_meta';` 추가. 이미 있으면 건너뛴다.

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/core/meta_prefs_test.dart
flutter analyze lib/core/meta_prefs.dart
git add lib/core/meta_prefs.dart lib/data/hive_boxes.dart test/core/meta_prefs_test.dart
git commit -m "feat(core): MetaPrefs wrapper for app_meta UI state"
```

---

### Task 3: `Haptics` 헬퍼 + `SemanticsAnnouncer`

**Files:**
- Create: `lib/core/ux/haptics.dart`
- Create: `lib/core/ux/semantics_announcer.dart`
- Create: `test/core/ux/haptics_test.dart`

- [ ] **Step 1: 햅틱 실패 테스트**

```dart
// test/core/ux/haptics_test.dart

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/ux/haptics.dart';

void main() {
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('ctaTap은 lightImpact 1회', () async {
    await Haptics.ctaTap();
    expect(calls.length, 1);
    expect(calls.first.arguments, 'HapticFeedbackType.lightImpact');
  });

  test('endTap은 mediumImpact 1회', () async {
    await Haptics.endTap();
    expect(calls.length, 1);
    expect(calls.first.arguments, 'HapticFeedbackType.mediumImpact');
  });
}
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/core/ux/haptics_test.dart
```

Expected: 컴파일 실패.

- [ ] **Step 3: 구현 — Haptics**

```dart
// lib/core/ux/haptics.dart
//
// 햅틱 트리거 단일 진입점. errorBuzz는 MetaPrefs 일일 카운터를 통해 호출 측에서 게이트한다.

import 'package:flutter/services.dart';

class Haptics {
  const Haptics._();

  static Future<void> ctaTap() => HapticFeedback.lightImpact();
  static Future<void> ttsCompleteTurn() => HapticFeedback.lightImpact();
  static Future<void> endTap() => HapticFeedback.mediumImpact();
  static Future<void> destructive() => HapticFeedback.mediumImpact();
  static Future<void> errorBuzz() => HapticFeedback.heavyImpact();
  static Future<void> selection() => HapticFeedback.selectionClick();
}
```

- [ ] **Step 4: 구현 — SemanticsAnnouncer**

```dart
// lib/core/ux/semantics_announcer.dart
//
// 통화 상태 변화 시 SemanticsService.announce에 위임. 150ms debounce로 같은 메시지 중복 차단.

import 'dart:async';
import 'dart:ui';

import 'package:flutter/semantics.dart';

class SemanticsAnnouncer {
  String? _last;
  Timer? _debounce;

  void announce(String message) {
    if (message == _last) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), () {
      _last = message;
      SemanticsService.announce(message, TextDirection.ltr);
    });
  }

  void dispose() {
    _debounce?.cancel();
  }
}
```

- [ ] **Step 5: 통과 확인 + 커밋**

```bash
flutter test test/core/ux/haptics_test.dart
flutter analyze lib/core/ux
git add lib/core/ux test/core/ux
git commit -m "feat(core): Haptics + SemanticsAnnouncer (debounced)"
```

---

### Task 4: 라우터 상수 + (라이프사이클·router·app.dart는 Task 13으로 이관)

> **구현 범위 조정 (2026-04-20):** Task 4 본문은 화면 파일에 의존(PermissionScreen/HomeScreen/CallScreen/SummaryScreen/DetailScreen)해 컴파일이 깨지므로, 본 태스크에서는 `AppRoutes` 상수 클래스와 `metaPrefsProvider` stub만 커밋한다. `onGenerateRoute`, `lib/core/lifecycle.dart`(전역 옵저버 자체를 폐기 — CallScreen 내부 `WidgetsBindingObserver` mixin으로 대체), `lib/app.dart` 재작성은 Task 13으로 이동.

**Files:**
- Create: `lib/core/router.dart` (constants only)
- ~~Create: `lib/core/lifecycle.dart`~~ → 폐기 (CallScreen mixin으로 대체)
- ~~Modify: `lib/app.dart` (라우터 마운트)~~ → Task 13
- Modify: `lib/core/di.dart` (`metaPrefsProvider` 추가)

라우팅은 의존성 추가 없이 `Navigator` + `MaterialApp(routes: ...)` 명명 라우트로 단순 구성. (gorouter 미도입.)

- [ ] **Step 1: `metaPrefsProvider` 추가**

`lib/core/di.dart` 끝에 추가:

```dart
final metaPrefsProvider = Provider<MetaPrefs>((_) {
  throw UnimplementedError('override in main()');
});
```

`lib/main.dart`의 ProviderScope overrides에 추가 (Task 12에서 한 번에 정리하지만, 지금 등록만 해두면 추후 import-only 변경으로 끝).

- [ ] **Step 2: `router.dart`**

```dart
// lib/core/router.dart
//
// 명명 라우트 단일 정의. 부팅 분기(권한 미허용 시 /permission)는 AppRoot가 처리.

import 'package:flutter/material.dart';

import '../features/call/call_screen.dart';
import '../features/detail/detail_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/permission_screen.dart';
import '../features/summary/summary_screen.dart';

class AppRoutes {
  static const permission = '/permission';
  static const home = '/';
  static const call = '/call';
  static const summary = '/summary';
  static const detail = '/detail'; // arguments: retrospect id (String)
}

Route<dynamic> onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.permission:
      return MaterialPageRoute(builder: (_) => const PermissionScreen());
    case AppRoutes.home:
      return MaterialPageRoute(builder: (_) => const HomeScreen());
    case AppRoutes.call:
      return MaterialPageRoute(builder: (_) => const CallScreen());
    case AppRoutes.summary:
      return MaterialPageRoute(builder: (_) => const SummaryScreen());
    case AppRoutes.detail:
      final id = settings.arguments as String;
      return MaterialPageRoute(builder: (_) => DetailScreen(retrospectId: id));
    default:
      return MaterialPageRoute(builder: (_) => const HomeScreen());
  }
}
```

- [ ] **Step 3: `lifecycle.dart`**

```dart
// lib/core/lifecycle.dart
//
// 앱 라이프사이클 → CallController 이벤트 디스패치. CallScreen만 활성 상태로 가정.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/call/call_controller.dart';
import '../features/call/call_event.dart';

class CallLifecycleObserver with WidgetsBindingObserver {
  CallLifecycleObserver(this._read);
  final T Function<T>(ProviderListenable<T>) _read;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _readControllerOrNull();
    if (controller == null) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        controller.handle(const Backgrounded());
      case AppLifecycleState.resumed:
        controller.handle(const Foregrounded());
      case AppLifecycleState.detached:
        // detached: 진행 중 통화 폐기. CallController는 여전히 메모리에 있을 수 있음.
        controller.handle(const UserDiscard());
    }
  }

  CallController? _readControllerOrNull() {
    try {
      return _read(callControllerProvider.notifier);
    } catch (_) {
      return null; // CallScreen이 살아있지 않으면 Provider 미초기화 — 무시.
    }
  }
}
```

- [ ] **Step 4: `app.dart` 갱신**

```dart
// lib/app.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'features/onboarding/permission_screen.dart';
import 'features/home/home_screen.dart';
import 'services/permission_service.dart';
import 'core/di.dart';

class AskMeTodayApp extends ConsumerWidget {
  const AskMeTodayApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ask_me_today',
      theme: buildDarkTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ko'),
      onGenerateRoute: onGenerateRoute,
      home: const _AppRoot(),
    );
  }
}

class _AppRoot extends ConsumerStatefulWidget {
  const _AppRoot();
  @override
  ConsumerState<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends ConsumerState<_AppRoot> {
  late Future<bool> _permissionsOk;

  @override
  void initState() {
    super.initState();
    _permissionsOk = _checkPermissions();
  }

  Future<bool> _checkPermissions() async {
    final svc = ref.read(permissionServiceProvider);
    final mic = await svc.status(AppPermission.microphone);
    final speech = await svc.status(AppPermission.speechRecognition);
    return mic == PermissionStatus.granted && speech == PermissionStatus.granted;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _permissionsOk,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(body: SizedBox.shrink());
        }
        return snap.data == true ? const HomeScreen() : const PermissionScreen();
      },
    );
  }
}
```

- [ ] **Step 5: analyze + 커밋(임시 — 다음 태스크에서 화면 생성 시 컴파일 통과)**

이 시점엔 `HomeScreen`/`PermissionScreen`/`CallScreen`/`SummaryScreen`/`DetailScreen`이 아직 없어 컴파일 실패한다. 다음 태스크에서 채우므로, **분석/커밋은 Task 11에서 일괄**. 본 태스크는 import 깨진 상태로 두고 다음 태스크 진행.

---

### Task 5: PermissionScreen

**Files:**
- Create: `lib/features/onboarding/permission_screen.dart`
- Create: `test/features/onboarding/permission_screen_test.dart`

- [ ] **Step 1: 위젯 테스트(스모크 수준)**

```dart
// test/features/onboarding/permission_screen_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/di.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/features/onboarding/permission_screen.dart';
import 'package:ask_me_today/services/permission_service.dart';

class _FakePermissionService implements PermissionService {
  PermissionStatus next = PermissionStatus.granted;
  int requestCount = 0;
  @override
  Future<PermissionStatus> status(AppPermission p) async => PermissionStatus.denied;
  @override
  Future<PermissionStatus> request(AppPermission p) async {
    requestCount++;
    return next;
  }
  @override
  Future<bool> openAppSettings() async => true;
}

void main() {
  testWidgets('Allow 버튼은 두 권한을 순차 요청한다', (tester) async {
    final fake = _FakePermissionService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [permissionServiceProvider.overrideWithValue(fake)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ko'),
          home: const PermissionScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('허용하기'));
    await tester.pump();

    expect(fake.requestCount, 2);
  });
}
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/features/onboarding/permission_screen_test.dart
```

Expected: 컴파일 실패(`PermissionScreen` 미정의).

- [ ] **Step 3: 구현**

```dart
// lib/features/onboarding/permission_screen.dart
//
// 권한 안내. 미허용/거부 시 "허용하기"로 OS 다이얼로그 트리거,
// permanentlyDenied면 설정 딥링크. 허용 후 HomeScreen으로 교체.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../services/permission_service.dart';
import '../home/home_screen.dart';

class PermissionScreen extends ConsumerStatefulWidget {
  const PermissionScreen({super.key});
  @override
  ConsumerState<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends ConsumerState<PermissionScreen> {
  bool _busy = false;
  bool _permanentlyDenied = false;

  Future<void> _request() async {
    setState(() => _busy = true);
    final svc = ref.read(permissionServiceProvider);
    final mic = await svc.request(AppPermission.microphone);
    final speech = await svc.request(AppPermission.speechRecognition);
    final granted =
        mic == PermissionStatus.granted && speech == PermissionStatus.granted;
    final permDenied = mic == PermissionStatus.permanentlyDenied ||
        speech == PermissionStatus.permanentlyDenied;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _permanentlyDenied = permDenied;
    });
    if (granted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 80),
              Text(l.permissionTitle, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 12),
              Text(
                _permanentlyDenied ? l.permissionRevisitBody : l.permissionBody,
                style: theme.textTheme.bodyMedium,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _busy ? null : (_permanentlyDenied
                      ? () => ref
                          .read(permissionServiceProvider)
                          .openAppSettings()
                      : _request),
                  child: Text(_permanentlyDenied
                      ? l.permissionOpenSettings
                      : l.permissionAllow),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/onboarding/permission_screen_test.dart
flutter analyze lib/features/onboarding test/features/onboarding
git add lib/features/onboarding test/features/onboarding
git commit -m "feat(onboarding): PermissionScreen with grant + settings link"
```

---

### Task 6: HomeController(헤더 카피·오프라인·gap)

**Files:**
- Create: `lib/features/home/home_controller.dart`
- Create: `test/features/home/home_controller_test.dart`
- Modify: `lib/core/di.dart` (`homeControllerProvider`, `nowProvider`)

`HomeController`는 1) 시간대+gap → 헤더 슬롯 산출 2) 오프라인 여부를 노출. CallController처럼 StateNotifier 대신 단순 `Notifier`/계산형 Provider도 가능하지만, 시간대 결정 로직 단위 테스트를 위해 명시 클래스로 분리.

- [ ] **Step 1: 실패 테스트**

```dart
// test/features/home/home_controller_test.dart

import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/features/home/home_controller.dart';
import 'package:ask_me_today/features/call/openers.dart';

void main() {
  group('headerSlot 결정', () {
    test('22:30 → night', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 22, 30),
        lastRetrospectAt: DateTime(2026, 4, 20, 9),
      );
      expect(slot, TimeSlot.night);
    });
    test('gap 4일 → returning3d (시간대보다 우선)', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 9),
        lastRetrospectAt: DateTime(2026, 4, 16, 9),
      );
      expect(slot, TimeSlot.returning3d);
    });
    test('gap 8일 → returning7d (3d보다 우선)', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 9),
        lastRetrospectAt: DateTime(2026, 4, 12, 9),
      );
      expect(slot, TimeSlot.returning7d);
    });
    test('회고 0건 → 시간대만 반영', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 7),
        lastRetrospectAt: null,
      );
      expect(slot, TimeSlot.morning);
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/features/home/home_controller_test.dart
```

Expected: 컴파일 실패.

- [ ] **Step 3: 구현**

```dart
// lib/features/home/home_controller.dart
//
// 홈 화면 부수 상태(헤더 슬롯·오프라인) 산출.
// 회고 리스트 자체는 retrospectsProvider(StreamProvider)로 직접 구독한다.

import '../call/openers.dart';

TimeSlot headerSlotFor({
  required DateTime now,
  required DateTime? lastRetrospectAt,
}) {
  if (lastRetrospectAt != null) {
    final gap = now.difference(lastRetrospectAt);
    if (gap.inDays >= 7) return TimeSlot.returning7d;
    if (gap.inDays >= 3) return TimeSlot.returning3d;
  }
  return slotOf(now);
}
```

> `slotOf`는 이미 `lib/features/call/openers.dart`에 존재. 재사용.

- [ ] **Step 4: 통과 + 커밋**

```bash
flutter test test/features/home/home_controller_test.dart
git add lib/features/home/home_controller.dart test/features/home/home_controller_test.dart
git commit -m "feat(home): headerSlotFor logic (slot + return-gap precedence)"
```

---

### Task 7: HomeScreen + RetrospectTile + EmptyState + OfflineBanner

**Files:**
- Create: `lib/features/home/home_screen.dart`
- Create: `lib/features/home/widgets/retrospect_tile.dart`
- Create: `lib/features/home/widgets/empty_state.dart`
- Create: `lib/features/home/widgets/offline_banner.dart`
- Create: `test/features/home/home_screen_test.dart`

- [ ] **Step 1: 위젯 테스트 — 빈/리스트/오프라인**

```dart
// test/features/home/home_screen_test.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:ask_me_today/core/di.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/core/meta_prefs.dart';
import 'package:ask_me_today/data/hive_boxes.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/data/repositories/retrospect_repository.dart';
import 'package:ask_me_today/features/home/home_screen.dart';
import 'package:ask_me_today/services/connectivity_service.dart';

class _FakeConnectivity implements ConnectivityService {
  _FakeConnectivity({required this.online});
  final bool online;
  @override
  Stream<bool> get isOnline => Stream<bool>.value(online);
  @override
  Future<bool> currentlyOnline() async => online;
}

late Directory _tempDir;

Future<RetrospectRepository> _bootRepo({List<Retrospect> seed = const []}) async {
  _tempDir = await Directory.systemTemp.createTemp('home_test');
  Hive.init(_tempDir.path);
  if (!Hive.isAdapterRegistered(HiveTypeIds.retrospect)) {
    Hive.registerAdapter(RetrospectAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.turn)) {
    Hive.registerAdapter(TurnAdapter());
  }
  final repo = RetrospectRepository();
  await repo.init();
  for (final r in seed) {
    await repo.save(r);
  }
  return repo;
}

Widget _wrap({required Widget child, required ProviderContainer container}) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ko'),
      home: child,
    ),
  );
}

void main() {
  tearDown(() async {
    await Hive.deleteFromDisk();
    if (await _tempDir.exists()) await _tempDir.delete(recursive: true);
  });

  testWidgets('빈 상태 — 일러스트 카피와 CTA 노출', (tester) async {
    final repo = await _bootRepo();
    final box = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    final container = ProviderContainer(overrides: [
      retrospectRepositoryProvider.overrideWithValue(repo),
      metaPrefsProvider.overrideWithValue(MetaPrefs(box)),
      connectivityServiceProvider
          .overrideWithValue(_FakeConnectivity(online: true)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(child: const HomeScreen(), container: container));
    await tester.pumpAndSettle();
    expect(find.text('아직 회고가 없어요'), findsOneWidget);
    expect(find.text('오늘 통화하기'), findsOneWidget);
  });

  testWidgets('리스트 — 회고 1건 노출', (tester) async {
    final repo = await _bootRepo(seed: [
      Retrospect(
        id: 'r1',
        createdAt: DateTime(2026, 4, 19, 22),
        durationSec: 180,
        turns: [Turn(speaker: 'user', text: '오늘 좀 힘들었어', at: DateTime(2026, 4, 19, 22))],
        summary: '오늘은 일이 많아 지쳤다.',
        keywords: ['피곤', '야근', '한숨'],
        mood: '😮‍💨',
      ),
    ]);
    final box = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    final container = ProviderContainer(overrides: [
      retrospectRepositoryProvider.overrideWithValue(repo),
      metaPrefsProvider.overrideWithValue(MetaPrefs(box)),
      connectivityServiceProvider
          .overrideWithValue(_FakeConnectivity(online: true)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(child: const HomeScreen(), container: container));
    await tester.pumpAndSettle();
    expect(find.text('오늘은 일이 많아 지쳤다.'), findsOneWidget);
    expect(find.text('#피곤'), findsOneWidget);
  });

  testWidgets('오프라인 — 배너 노출 + CTA 비활성', (tester) async {
    final repo = await _bootRepo();
    final box = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    final container = ProviderContainer(overrides: [
      retrospectRepositoryProvider.overrideWithValue(repo),
      metaPrefsProvider.overrideWithValue(MetaPrefs(box)),
      connectivityServiceProvider
          .overrideWithValue(_FakeConnectivity(online: false)),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(_wrap(child: const HomeScreen(), container: container));
    await tester.pumpAndSettle();
    expect(find.text('오프라인이야. 연결되면 다시 시작할 수 있어.'), findsOneWidget);
    final cta = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(cta.onPressed, isNull);
  });
}
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/features/home/home_screen_test.dart
```

Expected: 컴파일 실패.

- [ ] **Step 3: 구현 — `retrospect_tile.dart`**

```dart
// lib/features/home/widgets/retrospect_tile.dart

import 'package:flutter/material.dart';

import '../../../data/models/retrospect.dart';

class RetrospectTile extends StatelessWidget {
  const RetrospectTile({super.key, required this.retrospect, this.onTap});
  final Retrospect retrospect;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = retrospect;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1D),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DateBadge(date: r.createdAt),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.summary.isEmpty ? '원문만 저장됨' : r.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (r.keywords.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: r.keywords
                          .map((k) => Text('#$k',
                              style: const TextStyle(
                                  color: Color(0xFF7FFFD4),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500)))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    '${(r.durationSec / 60).ceil()}분 · ${r.mood.isEmpty ? '' : r.mood}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date});
  final DateTime date;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF7FFFD4), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${date.day}',
              style: const TextStyle(
                  color: Color(0xFFF4F4F5),
                  fontWeight: FontWeight.w500,
                  fontSize: 14)),
          Text('${date.month}월',
              style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 11)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: 구현 — `empty_state.dart`**

```dart
// lib/features/home/widgets/empty_state.dart

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/generated/app_localizations.dart';

class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          Icon(PhosphorIcons.regular.phoneCall,
              size: 64, color: const Color(0xFF52525B)),
          const SizedBox(height: 16),
          Text(l.homeEmptyTitle,
              style: const TextStyle(
                  color: Color(0xFFA1A1AA),
                  fontSize: 15,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(l.homeEmptySubtitle,
              style: const TextStyle(color: Color(0xFF52525B), fontSize: 13)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: 구현 — `offline_banner.dart`**

```dart
// lib/features/home/widgets/offline_banner.dart

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/generated/app_localizations.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(PhosphorIcons.regular.wifiSlash,
              size: 16, color: const Color(0xFFF59E0B)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(l.homeOfflineBanner,
                style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 6: 구현 — `home_screen.dart`**

```dart
// lib/features/home/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router.dart';
import '../../core/ux/haptics.dart';
import '../call/openers.dart';
import 'home_controller.dart';
import 'widgets/empty_state.dart';
import 'widgets/offline_banner.dart';
import 'widgets/retrospect_tile.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(retrospectsProvider);
    final onlineAsync = ref.watch(onlineProvider);
    final online = onlineAsync.maybeWhen(data: (v) => v, orElse: () => true);
    final now = DateTime.now();
    final lastAt = list.maybeWhen(
      data: (rs) => rs.isEmpty ? null : rs.first.createdAt,
      orElse: () => null,
    );
    final slot = headerSlotFor(now: now, lastRetrospectAt: lastAt);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: list.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Center(child: Text('잠깐 문제가 있어요.')),
            data: (items) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_headerText(l, slot),
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(_subText(l, slot, now),
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: online
                        ? () async {
                            await Haptics.ctaTap();
                            if (context.mounted) {
                              Navigator.of(context).pushNamed(AppRoutes.call);
                            }
                          }
                        : null,
                    child: Text(l.homeCtaPrimary),
                  ),
                ),
                if (!online) const OfflineBanner(),
                const SizedBox(height: 24),
                if (items.isEmpty)
                  const Expanded(child: HomeEmptyState())
                else ...[
                  Text(l.homePastSection,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemBuilder: (_, i) => RetrospectTile(
                        retrospect: items[i],
                        onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.detail,
                            arguments: items[i].id),
                      ),
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemCount: items.length,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _headerText(AppLocalizations l, TimeSlot slot) => switch (slot) {
        TimeSlot.morning => l.homeHeaderMorning,
        TimeSlot.day => l.homeHeaderDay,
        TimeSlot.evening => l.homeHeaderEvening,
        TimeSlot.night => l.homeHeaderNight,
        TimeSlot.returning3d => l.homeHeaderReturn3d,
        TimeSlot.returning7d => l.homeHeaderReturn7d,
      };

  String _subText(AppLocalizations l, TimeSlot slot, DateTime now) {
    final dateStr = DateFormat('y년 M월 d일 EEEE', 'ko').format(now);
    return switch (slot) {
      TimeSlot.morning => '$dateStr · ${l.homeSubMorning}',
      TimeSlot.day => '$dateStr · ${l.homeSubDay}',
      TimeSlot.evening => '$dateStr · ${l.homeSubEvening}',
      TimeSlot.night => '$dateStr · ${l.homeSubNight}',
      TimeSlot.returning3d => l.homeSubReturn3d,
      TimeSlot.returning7d => l.homeSubReturn7d,
    };
  }
}
```

`onlineProvider`는 `lib/core/di.dart`에 추가:

```dart
final onlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).isOnline;
});
```

- [ ] **Step 7: 통과 확인 + 커밋**

```bash
flutter test test/features/home
flutter analyze lib/features/home test/features/home
git add lib/features/home test/features/home lib/core/di.dart
git commit -m "feat(home): HomeScreen with header copy + tile + empty + offline"
```

---

### Task 8: 통화 위젯 — WaveOrb / StatusLabel / Captions / EndButton / CountdownOrb

**Files:**
- Create: `lib/features/call/widgets/wave_orb.dart`
- Create: `lib/features/call/widgets/status_label.dart`
- Create: `lib/features/call/widgets/captions.dart`
- Create: `lib/features/call/widgets/end_button.dart`
- Create: `lib/features/call/widgets/countdown_orb.dart`

테스트는 다음 태스크의 `CallScreen` 위젯 테스트에서 통합 검증. 위젯 자체는 순수 stateless/animation으로 단위 테스트 가치가 낮음.

- [ ] **Step 1: WaveOrb (상태별 외곽 링)**

```dart
// lib/features/call/widgets/wave_orb.dart
//
// 통화 화면 중앙 오브. CallState의 변종을 받아 외곽 링/내부 텍스트만 바꾼다.
// 애니메이션은 MediaQuery.disableAnimations 시 생략.

import 'package:flutter/material.dart';

enum OrbMode { aiSpeaking, listening, thinking, paused, error }

class WaveOrb extends StatefulWidget {
  const WaveOrb({super.key, required this.mode, this.statusText});
  final OrbMode mode;
  final String? statusText;

  @override
  State<WaveOrb> createState() => _WaveOrbState();
}

class _WaveOrbState extends State<WaveOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final ringColor = switch (widget.mode) {
      OrbMode.aiSpeaking || OrbMode.listening || OrbMode.thinking =>
        const Color(0xFF7FFFD4),
      OrbMode.paused => const Color(0xFF52525B),
      OrbMode.error => const Color(0xFFEF4444),
    };
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final scale = (widget.mode == OrbMode.aiSpeaking && !reduce)
            ? (0.95 + 0.10 * _ctrl.value)
            : 1.0;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 220,
            height: 220,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A1A1D),
              border: Border.all(color: ringColor, width: 2),
            ),
            child: Text(
              widget.statusText ?? '',
              style: const TextStyle(
                  color: Color(0xFFF4F4F5),
                  fontSize: 18,
                  fontWeight: FontWeight.w500),
            ),
          ),
        );
      },
    );
  }
}
```

> 점3 thinking 애니메이션과 listening 볼륨 매핑은 본 Plan 범위에서 생략(상수 펄스로 단순화). Phase 4 QA 단계에서 추가.

- [ ] **Step 2: StatusLabel**

```dart
// lib/features/call/widgets/status_label.dart
//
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
```

- [ ] **Step 3: Captions**

```dart
// lib/features/call/widgets/captions.dart

import 'package:flutter/material.dart';

class Captions extends StatelessWidget {
  const Captions({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF52525B), fontSize: 13),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: EndButton**

```dart
// lib/features/call/widgets/end_button.dart

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/ux/haptics.dart';

class EndButton extends StatelessWidget {
  const EndButton({super.key, required this.onTap});
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l.callEndA11y,
      child: Material(
        color: const Color(0xFFEF4444),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () async {
            await Haptics.endTap();
            await onTap();
          },
          child: SizedBox(
            width: 72,
            height: 72,
            child: Icon(PhosphorIcons.fill.phoneDisconnect,
                color: Colors.white, size: 32),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: CountdownOrb**

```dart
// lib/features/call/widgets/countdown_orb.dart

import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

class CountdownOrb extends StatelessWidget {
  const CountdownOrb({super.key, required this.value, required this.onCancel});
  final int value;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          child: TextButton(
            onPressed: onCancel,
            child: Text(l.callCountdownCancel,
                style: const TextStyle(color: Color(0xFFA1A1AA))),
          ),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$value',
                  style: const TextStyle(
                      color: Color(0xFF7FFFD4),
                      fontSize: 120,
                      fontWeight: FontWeight.w400)),
              const SizedBox(height: 16),
              Text(l.callCountdownCaption,
                  style:
                      const TextStyle(color: Color(0xFF52525B), fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 6: analyze + 커밋**

```bash
flutter analyze lib/features/call/widgets
git add lib/features/call/widgets
git commit -m "feat(call): orb/status/captions/end-button/countdown widgets"
```

---

### Task 9: 통화 바텀시트 + 인터럽션 다이얼로그

**Files:**
- Create: `lib/features/call/widgets/end_confirm_sheet.dart`
- Create: `lib/features/call/widgets/silence_end_sheet.dart`
- Create: `lib/features/call/widgets/interruption_dialog.dart`

세 위젯 모두 `showModalBottomSheet` / `showDialog`에서 호출되는 stateless 빌더. 호출은 CallScreen이 한다.

- [ ] **Step 1: EndConfirmSheet (`<30s` 사용자가 종료한 ConfirmingEnd)**

```dart
// lib/features/call/widgets/end_confirm_sheet.dart

import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

enum EndConfirmResult { continueCall, stop }

Future<EndConfirmResult?> showEndConfirmSheet(BuildContext context) {
  return showModalBottomSheet<EndConfirmResult>(
    context: context,
    backgroundColor: const Color(0xFF1A1A1D),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF52525B),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(l.endConfirmTitle,
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(l.endConfirmBody,
                  style: Theme.of(ctx).textTheme.bodyMedium),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(ctx).pop(EndConfirmResult.continueCall),
                  child: Text(l.endConfirmContinue),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    Navigator.of(ctx).pop(EndConfirmResult.stop),
                child: Text(l.endConfirmStop,
                    style: const TextStyle(color: Color(0xFFA1A1AA))),
              ),
            ],
          ),
        ),
      );
    },
  );
}
```

- [ ] **Step 2: SilenceEndSheet (15s 침묵 시 ConfirmingEnd)**

```dart
// lib/features/call/widgets/silence_end_sheet.dart

import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

enum SilenceEndResult { keepTalking, stopHere }

Future<SilenceEndResult?> showSilenceEndSheet(BuildContext context) {
  return showModalBottomSheet<SilenceEndResult>(
    context: context,
    backgroundColor: const Color(0xFF1A1A1D),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Text(l.silenceEndTitle,
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(l.silenceEndBody,
                  style: Theme.of(ctx).textTheme.bodyMedium),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(ctx).pop(SilenceEndResult.keepTalking),
                  child: Text(l.silenceEndContinue),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.of(ctx).pop(SilenceEndResult.stopHere),
                  child: Text(l.silenceEndStop),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
```

- [ ] **Step 3: InterruptionDialog (Paused 복귀 시)**

```dart
// lib/features/call/widgets/interruption_dialog.dart

import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

enum InterruptionChoice { resume, saveSoFar, discard }

Future<InterruptionChoice?> showInterruptionDialog(BuildContext context) {
  return showDialog<InterruptionChoice>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      return AlertDialog(
        backgroundColor: const Color(0xFF1A1A1D),
        title: Text(l.interruptionTitle),
        content: Text(l.interruptionBody),
        actionsAlignment: MainAxisAlignment.end,
        actions: [
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(InterruptionChoice.resume),
            child: Text(l.interruptionResume),
          ),
          OutlinedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(InterruptionChoice.saveSoFar),
            child: Text(l.interruptionSaveSoFar),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(ctx).pop(InterruptionChoice.discard),
            child: Text(l.interruptionDiscard,
                style: const TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      );
    },
  );
}
```

- [ ] **Step 4: analyze + 커밋**

```bash
flutter analyze lib/features/call/widgets
git add lib/features/call/widgets
git commit -m "feat(call): end-confirm + silence-end sheets + interruption dialog"
```

---

### Task 10: CallScreen + `callControllerProvider`

**Files:**
- Create: `lib/features/call/call_screen.dart`
- Modify: `lib/core/di.dart` (`callControllerProvider`)
- Create: `test/features/call/call_screen_status_test.dart`

`callControllerProvider`는 `StateNotifierProvider.autoDispose<CallController, CallState>`. CallScreen 진입 시 자동 생성, pop 시 dispose.

- [ ] **Step 1: di.dart에 Provider 추가**

```dart
// lib/core/di.dart에 append

final callControllerProvider =
    StateNotifierProvider.autoDispose<CallController, CallState>((ref) {
  final prefs = ref.watch(metaPrefsProvider);
  return CallController(
    stt: ref.watch(sttServiceProvider),
    tts: ref.watch(ttsServiceProvider),
    audio: ref.watch(audioSessionServiceProvider),
    llm: ref.watch(llmPortProvider),
    wakelock: ref.watch(wakelockControllerProvider),
    now: DateTime.now,
    lastOpener: prefs.lastOpener,
    gapSinceLast: null, // HomeController에서 계산해 family로 주입할 수 있으나 MVP는 null
  );
});
```

import `import '../features/call/call_controller.dart';` 등 보강.

- [ ] **Step 2: CallScreen 구현**

```dart
// lib/features/call/call_screen.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router.dart';
import '../../core/ux/semantics_announcer.dart';
import 'call_controller.dart';
import 'call_event.dart';
import 'call_state.dart';
import 'widgets/captions.dart';
import 'widgets/countdown_orb.dart';
import 'widgets/end_button.dart';
import 'widgets/end_confirm_sheet.dart';
import 'widgets/interruption_dialog.dart';
import 'widgets/silence_end_sheet.dart';
import 'widgets/wave_orb.dart';
import 'widgets/status_label.dart';

class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key});
  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen>
    with WidgetsBindingObserver {
  final _announcer = SemanticsAnnouncer();
  bool _sheetOpen = false;
  bool _dialogOpen = false;
  StreamSubscription<bool>? _onlineSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(callControllerProvider.notifier).handle(const StartCall());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _announcer.dispose();
    _onlineSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = ref.read(callControllerProvider.notifier);
    if (state == AppLifecycleState.resumed) {
      c.handle(const Foregrounded());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      c.handle(const Backgrounded());
    } else if (state == AppLifecycleState.detached) {
      c.handle(const UserDiscard());
    }
  }

  Future<void> _handleConfirmingEnd() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    final result = await showEndConfirmSheet(context);
    _sheetOpen = false;
    if (!mounted) return;
    final c = ref.read(callControllerProvider.notifier);
    if (result == EndConfirmResult.continueCall) {
      c.handle(const UserContinue());
    } else if (result == EndConfirmResult.stop) {
      c.handle(const UserConfirmEnd());
    }
  }

  Future<void> _handlePaused(Paused state) async {
    if (_dialogOpen) return;
    if (state.reason == PauseReason.crisis) return; // crisis는 다이얼로그 없음
    _dialogOpen = true;
    final choice = await showInterruptionDialog(context);
    _dialogOpen = false;
    if (!mounted) return;
    final c = ref.read(callControllerProvider.notifier);
    switch (choice) {
      case InterruptionChoice.resume:
      case null:
        c.handle(const UserContinue());
      case InterruptionChoice.saveSoFar:
        c.handle(const UserConfirmEnd());
      case InterruptionChoice.discard:
        c.handle(const UserDiscard());
    }
  }

  void _onStateChange(CallState? prev, CallState next) {
    final l = AppLocalizations.of(context);
    final msg = switch (next) {
      Starting() => l.a11yAnnounceStarting,
      AiSpeaking() => l.a11yAnnounceAiSpeaking,
      Listening() => l.a11yAnnounceListening,
      Thinking() => l.a11yAnnounceThinking,
      Paused() => l.a11yAnnouncePaused,
      ConfirmingEnd() => l.a11yAnnounceConfirmingEnd,
      Summarizing() => l.a11yAnnounceSummarizing,
      _ => null,
    };
    if (msg != null) _announcer.announce(msg);

    if (next is ConfirmingEnd) _handleConfirmingEnd();
    if (next is Paused) _handlePaused(next);
    if (next is Done) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.summary);
    }
    if (next is Fatal) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CallState>(callControllerProvider, _onStateChange);
    final state = ref.watch(callControllerProvider);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: Center(child: _ElapsedLabel(state: state)),
              ),
              Center(child: _CenterStage(state: state)),
              Positioned(
                bottom: 70,
                left: 0,
                right: 0,
                child: Center(
                  child: EndButton(
                    onTap: () async {
                      ref
                          .read(callControllerProvider.notifier)
                          .handle(const UserEnd());
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterStage extends StatelessWidget {
  const _CenterStage({required this.state});
  final CallState state;
  @override
  Widget build(BuildContext context) {
    if (state is Starting) {
      final s = state as Starting;
      return CountdownOrb(
        value: s.countdown,
        onCancel: () => ProviderScope.containerOf(context)
            .read(callControllerProvider.notifier)
            .handle(const UserCancelStarting()),
      );
    }
    final mode = switch (state) {
      AiSpeaking() => OrbMode.aiSpeaking,
      Listening() || Transcribing() => OrbMode.listening,
      Thinking() => OrbMode.thinking,
      Paused() => OrbMode.paused,
      Fatal() => OrbMode.error,
      _ => OrbMode.listening,
    };
    final caption = switch (state) {
      Transcribing(:final partial) => partial,
      _ => '',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WaveOrb(mode: mode, statusText: statusLabelFor(context, state)),
        const SizedBox(height: 24),
        Captions(text: caption),
      ],
    );
  }
}

class _ElapsedLabel extends StatelessWidget {
  const _ElapsedLabel({required this.state});
  final CallState state;
  @override
  Widget build(BuildContext context) {
    final d = state.elapsed;
    final mm = d.inMinutes.toString().padLeft(2, '0');
    final ss = (d.inSeconds % 60).toString().padLeft(2, '0');
    return Text('$mm:$ss',
        style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 14));
  }
}
```

> 침묵 종료 제안 바텀시트(SilenceEndSheet)는 controller가 `Listening → ConfirmingEnd` (silence 분기)로 갈 때 호출되어야 한다. 본 MVP에선 EndConfirmSheet를 공통으로 사용 — 두 sheet UI가 거의 동일하므로 PRD 톤에 큰 손해 없음. UI_GUIDE §14.6의 침묵 sheet는 Phase 4에서 분기 추가 예정. (이 결정은 plan 내 한정.)

- [ ] **Step 3: 위젯 테스트 — 상태별 라벨**

```dart
// test/features/call/call_screen_status_test.dart

import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/features/call/call_state.dart';
import 'package:ask_me_today/features/call/widgets/status_label.dart';

void main() {
  testWidgets('AiSpeaking → "말하는 중"', (tester) async {
    String? label;
    await tester.pumpWidget(Localizations(
      locale: const Locale('ko'),
      delegates: AppLocalizations.localizationsDelegates,
      child: Builder(builder: (ctx) {
        label = statusLabelFor(ctx, const AiSpeaking(text: ''));
        return const SizedBox();
      }),
    ));
    await tester.pump();
    expect(label, '말하는 중');
  });

  testWidgets('Listening 8s+ silence → "준비되면 얘기해줘"', (tester) async {
    String? label;
    await tester.pumpWidget(Localizations(
      locale: const Locale('ko'),
      delegates: AppLocalizations.localizationsDelegates,
      child: Builder(builder: (ctx) {
        label = statusLabelFor(ctx,
            const Listening(firstTurn: false, silenceAccumMs: 9000));
        return const SizedBox();
      }),
    ));
    await tester.pump();
    expect(label, '준비되면 얘기해줘');
  });
}
```

- [ ] **Step 4: 통과 확인 + 커밋**

```bash
flutter test test/features/call
flutter analyze lib/features/call lib/core/di.dart
git add lib/features/call/call_screen.dart test/features/call lib/core/di.dart
git commit -m "feat(call): CallScreen wiring + callControllerProvider"
```

---

### Task 11: SummaryController + SummaryScreen

**Files:**
- Create: `lib/features/summary/summary_controller.dart`
- Create: `lib/features/summary/summary_screen.dart`
- Modify: `lib/core/di.dart` (`summaryControllerProvider`)
- Create: `test/features/summary/summary_controller_test.dart`

CallController의 `Done(draft)` 결과를 SummaryScreen에서 받아서 저장/버리기. 마이크로 리워드 토스트는 저장 직후 홈 복귀 시 노출(MetaPrefs 카운터 업데이트).

- [ ] **Step 1: SummaryController 구현 (계산형)**

```dart
// lib/features/summary/summary_controller.dart
//
// 저장/버리기 + 마이크로 리워드 메시지 결정.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/meta_prefs.dart';
import '../../data/models/retrospect.dart';
import '../../data/repositories/retrospect_repository.dart';

class SummaryController {
  SummaryController({
    required this.repo,
    required this.prefs,
    required this.now,
  });
  final RetrospectRepository repo;
  final MetaPrefs prefs;
  final DateTime Function() now;

  Future<bool> save(Retrospect draft) async {
    final res = await repo.save(draft);
    if (res.isErr) return false;
    await prefs.setRewardLastShown(now());
    if (prefs.lastOpener == null) {
      // first save → no opener yet; still fine
    }
    return true;
  }

  String pickRewardMessage(AppLocalizations l, {required int consecutiveDays}) {
    if (consecutiveDays >= 3) return l.rewardDay3;
    if (consecutiveDays == 2) return l.rewardDay2;
    return l.rewardDefault;
  }
}

final summaryControllerProvider = Provider.autoDispose<SummaryController>((ref) {
  return SummaryController(
    repo: ref.watch(retrospectRepositoryProvider),
    prefs: ref.watch(metaPrefsProvider),
    now: DateTime.now,
  );
});
```

- [ ] **Step 2: SummaryController 테스트**

```dart
// test/features/summary/summary_controller_test.dart

import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/core/meta_prefs.dart';
import 'package:ask_me_today/data/hive_boxes.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/data/repositories/retrospect_repository.dart';
import 'package:ask_me_today/features/summary/summary_controller.dart';

void main() {
  late Directory dir;
  late RetrospectRepository repo;
  late MetaPrefs prefs;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('summary_ctrl');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(HiveTypeIds.retrospect)) {
      Hive.registerAdapter(RetrospectAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveTypeIds.turn)) {
      Hive.registerAdapter(TurnAdapter());
    }
    repo = RetrospectRepository();
    await repo.init();
    final box = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
    prefs = MetaPrefs(box);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('save() persists retrospect and updates rewardLastShown', () async {
    final ctrl = SummaryController(
      repo: repo,
      prefs: prefs,
      now: () => DateTime(2026, 4, 20, 23),
    );
    final ok = await ctrl.save(Retrospect(
      id: 'x',
      createdAt: DateTime(2026, 4, 20, 23),
      durationSec: 120,
      turns: const [],
      summary: '오늘은 평온',
      keywords: const ['평온', '조용', '쉼'],
      mood: '🙂',
    ));
    expect(ok, isTrue);
    expect((await repo.getById('x'))?.summary, '오늘은 평온');
    expect(prefs.rewardLastShown?.day, 20);
  });

  testWidgets('pickRewardMessage 분기', (tester) async {
    String? day1;
    String? day2;
    String? day3;
    final ctrl = SummaryController(
      repo: repo,
      prefs: prefs,
      now: DateTime.now,
    );
    await tester.pumpWidget(Localizations(
      locale: const Locale('ko'),
      delegates: AppLocalizations.localizationsDelegates,
      child: Builder(builder: (ctx) {
        final l = AppLocalizations.of(ctx);
        day1 = ctrl.pickRewardMessage(l, consecutiveDays: 1);
        day2 = ctrl.pickRewardMessage(l, consecutiveDays: 2);
        day3 = ctrl.pickRewardMessage(l, consecutiveDays: 5);
        return const SizedBox();
      }),
    ));
    expect(day1, '잘 들었어요.');
    expect(day2, '오늘도 고마워.');
    expect(day3, '3일째 같이 있네. 고마워.');
  });
}
```

- [ ] **Step 3: SummaryScreen 구현**

CallController는 `Done(draft: Retrospect?)`를 마지막 상태로 가지고 있다. SummaryScreen은 해당 draft를 읽기만 하는 형태로 구현(Provider 추가).

```dart
// lib/features/summary/summary_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router.dart';
import '../call/call_controller.dart';
import '../call/call_state.dart';
import 'summary_controller.dart';

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(callControllerProvider);
    final draft = state is Done ? state.draft : null;
    final ctrl = ref.read(summaryControllerProvider);

    if (state is Summarizing) {
      return Scaffold(
        body: SafeArea(
          child: Center(child: Text(l.summaryLoadingP1)),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              if (draft != null && draft.mood.isNotEmpty)
                Center(
                  child: Text(draft.mood,
                      style: const TextStyle(fontSize: 48)),
                ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  draft == null ? l.summaryFailedTitle : l.summaryTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 16),
              if (draft == null)
                Text(l.summaryFailedBody,
                    style: Theme.of(context).textTheme.bodyMedium)
              else ...[
                Text(draft.summary, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: draft.keywords
                      .map((k) => Text('#$k',
                          style: const TextStyle(
                              color: Color(0xFF7FFFD4),
                              fontSize: 12,
                              fontWeight: FontWeight.w500)))
                      .toList(),
                ),
              ],
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context)
                          .pushNamedAndRemoveUntil(
                              AppRoutes.home, (_) => false),
                      child: Text(l.summaryDiscard),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (draft != null)
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final ok = await ctrl.save(draft);
                          if (!context.mounted) return;
                          if (ok) {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                                AppRoutes.home, (_) => false);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l.toastSaveFailed)));
                          }
                        },
                        child: Text(l.summarySave),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 통과 + 커밋**

```bash
flutter test test/features/summary
flutter analyze lib/features/summary
git add lib/features/summary test/features/summary lib/core/di.dart
git commit -m "feat(summary): SummaryController + SummaryScreen"
```

---

### Task 12: DetailScreen + 삭제 다이얼로그

**Files:**
- Create: `lib/features/detail/detail_screen.dart`
- Create: `test/features/detail/detail_screen_test.dart`

- [ ] **Step 1: 위젯 테스트 — 펼치기 토글 + 삭제**

```dart
// test/features/detail/detail_screen_test.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:ask_me_today/core/di.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/data/hive_boxes.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/data/repositories/retrospect_repository.dart';
import 'package:ask_me_today/features/detail/detail_screen.dart';

late Directory _dir;
Future<RetrospectRepository> _boot() async {
  _dir = await Directory.systemTemp.createTemp('detail_test');
  Hive.init(_dir.path);
  if (!Hive.isAdapterRegistered(HiveTypeIds.retrospect)) {
    Hive.registerAdapter(RetrospectAdapter());
  }
  if (!Hive.isAdapterRegistered(HiveTypeIds.turn)) {
    Hive.registerAdapter(TurnAdapter());
  }
  final repo = RetrospectRepository();
  await repo.init();
  await repo.save(Retrospect(
    id: 'r',
    createdAt: DateTime(2026, 4, 19, 22),
    durationSec: 180,
    turns: [
      Turn(speaker: 'ai', text: '오늘 어땠어?', at: DateTime(2026, 4, 19, 22)),
      Turn(speaker: 'user', text: '좀 힘들었어', at: DateTime(2026, 4, 19, 22)),
    ],
    summary: '오늘은 지친 하루.',
    keywords: const ['피곤', '쉼', '기다림'],
    mood: '😮‍💨',
  ));
  return repo;
}

void main() {
  tearDown(() async {
    await Hive.deleteFromDisk();
    if (await _dir.exists()) await _dir.delete(recursive: true);
  });

  testWidgets('원문 토글 → 말풍선 노출', (tester) async {
    final repo = await _boot();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [retrospectRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('ko'),
          home: const DetailScreen(retrospectId: 'r'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('좀 힘들었어'), findsNothing);
    await tester.tap(find.text('대화 원문 보기'));
    await tester.pumpAndSettle();
    expect(find.text('좀 힘들었어'), findsOneWidget);
  });
}
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/features/detail/detail_screen_test.dart
```

Expected: 컴파일 실패.

- [ ] **Step 3: 구현**

```dart
// lib/features/detail/detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/ux/haptics.dart';
import '../../data/models/retrospect.dart';

class DetailScreen extends ConsumerStatefulWidget {
  const DetailScreen({super.key, required this.retrospectId});
  final String retrospectId;
  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  bool _expanded = false;
  Future<Retrospect?>? _fut;

  @override
  void initState() {
    super.initState();
    _fut = ref.read(retrospectRepositoryProvider).getById(widget.retrospectId);
  }

  Future<void> _confirmDelete() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.detailDeleteDialogTitle),
        content: Text(l.detailDeleteDialogBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l.detailDeleteCancel)),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l.detailDeleteConfirm)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await Haptics.destructive();
    await ref.read(retrospectRepositoryProvider).delete(widget.retrospectId);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.detailDeletedToast)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: Color(0xFFA1A1AA)),
            onSelected: (v) {
              if (v == 'delete') _confirmDelete();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'delete', child: Text(l.detailDeleteMenu)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<Retrospect?>(
          future: _fut,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final r = snap.data;
            if (r == null) {
              return const Center(child: Text('기록이 없어요.'));
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                if (r.mood.isNotEmpty)
                  Center(
                      child: Text(r.mood, style: const TextStyle(fontSize: 48))),
                const SizedBox(height: 8),
                Text(r.summary,
                    style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: r.keywords
                      .map((k) => Text('#$k',
                          style: const TextStyle(
                              color: Color(0xFF7FFFD4),
                              fontSize: 12,
                              fontWeight: FontWeight.w500)))
                      .toList(),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_expanded
                          ? l.detailRawToggleHide
                          : l.detailRawToggleShow),
                      const SizedBox(width: 4),
                      Icon(_expanded
                          ? PhosphorIcons.regular.caretUp
                          : PhosphorIcons.regular.caretDown),
                    ],
                  ),
                ),
                if (_expanded)
                  ...r.turns.map(
                    (t) => Align(
                      alignment: t.speaker == 'user'
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: t.speaker == 'user'
                              ? Colors.transparent
                              : const Color(0xFF1A1A1D),
                          border: t.speaker == 'user'
                              ? Border.all(
                                  color: const Color(0xFF7FFFD4), width: 1.5)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(t.text),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 통과 + 커밋**

```bash
flutter test test/features/detail
flutter analyze lib/features/detail
git add lib/features/detail test/features/detail
git commit -m "feat(detail): DetailScreen with raw transcript toggle + delete"
```

---

### Task 13: 코치마크 + main.dart 마운트 + 풀 빌드 검증

**Files:**
- Create: `lib/core/ux/coachmark.dart`
- Modify: `lib/main.dart` (`metaPrefsProvider` override 등록)
- Modify: `lib/features/home/home_screen.dart` (코치마크 호출)

- [ ] **Step 1: Coachmark 위젯**

```dart
// lib/core/ux/coachmark.dart
//
// 단발성 말풍선 1회 노출. MetaPrefs에 seen 플래그 기록.
// 호출 측: WidgetsBinding.instance.addPostFrameCallback에서 maybeShow().

import 'package:flutter/material.dart';

import '../meta_prefs.dart';

Future<void> maybeShowCoachmark({
  required BuildContext context,
  required MetaPrefs prefs,
  required String key,
  required String message,
  Duration autoDismissAfter = const Duration(seconds: 3),
}) async {
  if (prefs.hasSeenCoachmark(key)) return;
  await prefs.markCoachmarkSeen(key);
  if (!context.mounted) return;
  final entry = OverlayEntry(builder: (ctx) {
    return Positioned(
      bottom: 120,
      left: 32,
      right: 32,
      child: Material(
        color: const Color(0xFFF4F4F5),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF0E0E10), fontSize: 13)),
        ),
      ),
    );
  });
  Overlay.of(context, rootOverlay: true).insert(entry);
  await Future<void>.delayed(autoDismissAfter);
  entry.remove();
}
```

`HomeScreen.build` 안 `addPostFrameCallback`에서 `home_cta` 키로, `CallScreen.initState`에서 `call_first` 키로 호출.

- [ ] **Step 2: HomeScreen 코치마크 훅**

`HomeScreen.build` 시작부에 추가:

```dart
WidgetsBinding.instance.addPostFrameCallback((_) {
  maybeShowCoachmark(
    context: context,
    prefs: ref.read(metaPrefsProvider),
    key: 'home_cta',
    message: l.homeCoachmark,
  );
});
```

- [ ] **Step 3: CallScreen 코치마크 훅**

`_CallScreenState.initState`의 postFrameCallback 안에 한 줄 더:

```dart
maybeShowCoachmark(
  context: context,
  prefs: ref.read(metaPrefsProvider),
  key: 'call_first',
  message: AppLocalizations.of(context).callCoachmark,
);
```

- [ ] **Step 4: main.dart에 metaPrefs override 추가**

```dart
// main.dart 추가 라인

import 'package:hive/hive.dart';
import 'core/meta_prefs.dart';
import 'data/hive_boxes.dart';

// runApp 직전에:
final metaBox = await Hive.openBox<dynamic>(HiveBoxes.appMeta);
final prefs = MetaPrefs(metaBox);

runApp(
  ProviderScope(
    overrides: [
      retrospectRepositoryProvider.overrideWithValue(repo),
      sttServiceProvider.overrideWithValue(stt),
      ttsServiceProvider.overrideWithValue(tts),
      audioSessionServiceProvider.overrideWithValue(audio),
      metaPrefsProvider.overrideWithValue(prefs),
    ],
    child: const AskMeTodayApp(),
  ),
);
```

- [ ] **Step 5: 전체 analyze + 테스트 + 빌드**

```bash
flutter analyze
flutter test
flutter build apk --debug
flutter build ios --no-codesign --debug
```

Expected: analyze 0 issues, 모든 테스트 PASS, 두 빌드 모두 성공.

- [ ] **Step 6: 시뮬레이터/에뮬레이터 부팅 스모크 (수동)**

```bash
cd ios && pod install && cd ..
flutter run -d <simulator-id>
flutter run -d <emulator-id>
```

Expected:
- 첫 실행: 권한 화면이 뜨고 "허용하기" 탭 시 OS 다이얼로그 → 허용 → 홈으로 이동.
- 홈: 시간대에 맞는 헤더 카피, "오늘 통화하기" CTA, 빈 상태 일러스트 노출.
- CTA 탭: 통화 화면 진입 → 카운트다운 3·2·1 후 오브 노출(시뮬레이터 STT는 실제 동작 안 함, dev STT 우회는 Phase 4에서 추가).
- 종료 버튼 탭: 30s 미만이면 바텀시트 → "그만하기" 시 요약 화면(빈/실패) → 홈 복귀.

- [ ] **Step 7: Phase 3 완료 마커**

```bash
git add lib/core/ux/coachmark.dart lib/main.dart lib/features/home/home_screen.dart lib/features/call/call_screen.dart
git commit -m "feat(ux): coachmark hook + Phase 3 wire-up complete"

git commit --allow-empty -m "chore(phase-3): UI screens + UX glue done, builds green"
```

---

## Verification

- [ ] `flutter analyze` 0 issues
- [ ] `flutter test` 전체 PASS (Phase 2b/2c 기존 60+ + Phase 3 신규 위젯/단위 테스트 추가)
- [ ] `flutter build apk --debug` 성공
- [ ] `flutter build ios --no-codesign --debug` 성공
- [ ] iOS 시뮬레이터에서 부팅 → 권한 화면 → 홈 → CTA → 통화 화면(카운트다운까지) 흐름 확인
- [ ] Android 에뮬레이터에서 동일 흐름 확인
- [ ] 다크 모드 + 세로 고정 + Pretendard 적용 시각 확인
- [ ] ARB 키 누락 없음(코드젠 후 generated 파일에 모든 키 getter 존재)
- [ ] CLAUDE.md 커밋 전 체크리스트 통과: 하드코딩 문자열 없음, `Duration` 하드코딩 없음, PII 로그 없음, 강박 문구 없음, AI 발화 규칙 유지

## 실기기 검증 (Phase 4 QA로 이관)

- [ ] iOS/Android 실기에서 통화 골든 패스 1분 30초 완주
- [ ] 침묵 4s/8s/15s 트리거 실기 확인
- [ ] 인터럽션(전화 수신/알람) 시 Paused 다이얼로그
- [ ] 백그라운드 10분 초과 시 세션 폐기
- [ ] BT 이어폰 라우트 전환
- [ ] 권한 영구 거부 시 설정 딥링크
- [ ] VoiceOver/TalkBack으로 홈→통화→요약→저장 완주
- [ ] 다이나믹 타입 +30%에서 깨짐 없음

## 다음 Plan

- **Phase 4 — 인터럽션·백그라운드·위기 UI 통합 + 마이크로 리워드 토스트 노출 + dev STT 모의 토글**: CallController 라이프사이클 다이얼로그 실기 검증, 토스트 디자인(`#242428` 배경, 시맨틱 컬러), `Haptics.errorBuzz` 일일 카운터 적용, 캡션 항상-표시 설정 노출.
- **Phase 5 — QA 체크리스트(E01–E34) + 통합 테스트 + 릴리즈 빌드 준비**: PRD §13 DoD, ARB 회귀, 보안 체크리스트, ADR-005 서버 프록시 결정.

## Phase 3 종료 시 Phase 4로 이관된 항목 (2026-04-21)

코드 리뷰에서 짚인 issue 중 Phase 3 범위 밖이라 의도적으로 보류:

- **`_AppRoot` 권한 FutureBuilder는 한 번만 평가됨.** 사용자가 iOS Settings에서 권한 허가 후 앱 복귀 시 `PermissionScreen`이 그대로 남는다. `WidgetsBindingObserver`로 `resumed` 시 재평가하도록 수정. CLAUDE.md "권한 영구 거부 시 설정 딥링크" 실기 검증 항목과 묶어서 Phase 4 QA에서 처리.
- **`SummaryController.pickRewardMessage`는 dead code이며 `rewardDay3` ARB 카피("3일째 같이 있네. 고마워.")가 ADR-026 streak 표시 금지와 회색지대.** 토스트 surface 와이어업 전 product 결정 필요: (a) 비-streak 어휘로 카피 교체, 또는 (b) 함수와 `rewardDay2`/`rewardDay3` 키 삭제. Phase 4에서 "마이크로 리워드 토스트 노출" 작업 시작 시 결정.
- **`test/helpers.dart::openSeenMetaPrefs` 테스트 간 `Hive.init` 경로 충돌 가능성.** 현재는 boxSuffix로 이름 충돌만 회피. 테스트 isolate 공유 환경에서 fragility가 나타나면 Phase 4에서 단일 setUpAll 패턴으로 정리.
- **`_AppRoot` 권한 체크 동안 1프레임 빈 화면.** Low-end Android에서만 미세하게 감지. Phase 4 polish — `main()`에서 사전 평가 후 `initialRoute` 결정으로 fix 가능.
