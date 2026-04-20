# 아키텍처

> 버전 0.2 — 2026-04-20  
> 읽기 순서: PRD → 본 문서 → ADR  
> 이 문서는 **어떻게** 구현할지를 다룬다. **무엇**(요구)은 PRD, **왜**(결정 근거)는 ADR.

## 1. 스택 개요
- **프레임워크**: Flutter 3.x (Dart 3)
- **최소 지원**: iOS 14 / Android 8 (API 26)
- **상태 관리**: Riverpod (`flutter_riverpod`)
- **로컬 저장**: Hive (`hive`, `hive_flutter`)
- **음성**: `speech_to_text` (STT), `flutter_tts` (TTS)
- **네트워크**: `http` (OpenAI Chat Completions)
- **권한**: `permission_handler`
- **연결성**: `connectivity_plus`
- **환경**: `flutter_dotenv`
- **화면 유지**: `wakelock_plus` (통화 중 화면 꺼짐 방지, ADR-025)
- **기타**: `uuid`, `intl`, `phosphor_flutter`, `haptic_feedback` (또는 기본 `HapticFeedback`)

## 2. 디렉토리 구조 (파일별 책임)
```
lib/
├── main.dart                    # 앱 진입점. Hive·dotenv 초기화만. UI 책임 없음
├── app.dart                     # MaterialApp, 테마, 라우팅 정의
├── core/
│   ├── env.dart                 # dotenv 로드, OPENAI_API_KEY 접근자만
│   ├── di.dart                  # Riverpod providers 모음
│   ├── theme.dart               # 다크 테마 토큰
│   ├── router.dart              # 화면 네비게이션 정의
│   ├── logger.dart              # 자체 Logger (PII 마스킹, release 빌드에선 no-op)
│   ├── lifecycle.dart           # AppLifecycleState 관찰자
│   └── result.dart              # Result<T, AppError> 공통 반환 타입
├── data/
│   ├── models/
│   │   ├── retrospect.dart      # Hive 어댑터 포함
│   │   └── turn.dart
│   ├── hive_boxes.dart          # 박스 이름·버전 상수, 오픈/마이그레이션
│   └── repositories/
│       └── retrospect_repository.dart  # Hive 접근 단일 창구
├── services/
│   ├── stt_service.dart         # speech_to_text 래퍼
│   ├── tts_service.dart         # flutter_tts 래퍼
│   ├── llm_service.dart         # OpenAI 호출 + 요약 JSON 파싱
│   ├── audio_session_service.dart # iOS AVAudioSession / Android AudioFocus
│   └── connectivity_service.dart  # 온/오프라인 상태 스트림
├── features/
│   ├── onboarding/
│   │   └── permission_screen.dart
│   ├── home/
│   │   ├── home_screen.dart
│   │   ├── home_controller.dart
│   │   └── widgets/
│   │       ├── retrospect_tile.dart
│   │       └── empty_state.dart
│   ├── call/
│   │   ├── call_screen.dart
│   │   ├── call_controller.dart  # 상태 머신 (StateNotifier)
│   │   ├── call_state.dart       # sealed class 상태 정의
│   │   ├── call_event.dart       # 전이 이벤트
│   │   ├── prompt.dart           # System prompt 빌더
│   │   ├── error_policy.dart     # recoverable / fatal 판단 규칙
│   │   └── widgets/
│   │       ├── wave_orb.dart
│   │       ├── status_label.dart
│   │       └── end_button.dart
│   ├── summary/
│   │   ├── summary_screen.dart
│   │   └── summary_controller.dart
│   └── detail/
│       └── detail_screen.dart

test/
├── data/                        # Repository 단위 테스트
├── services/                    # llm_service 파싱 테스트, STT/TTS 어댑터
├── features/call/               # 상태 머신 전이 테스트 (가장 집중)
└── widget/                      # 홈·요약 위젯 테스트
```

### 파일별 "하지 않는 것"
| 파일 | 하지 않음 |
|------|-----------|
| `main.dart` | UI 빌드, Provider 정의 |
| `app.dart` | 비즈니스 로직, Hive 접근 |
| `services/*` | 위젯 트리 참조, Navigator 호출 |
| `features/**/widgets/*` | Hive·네트워크 직접 호출 (Controller 경유) |
| `data/repositories/*` | UI·상태 관리 참조 |
| `core/logger.dart` | release 빌드에서 사용자 발화·응답 원문 출력 |

## 3. 패턴 원칙
- **Feature-first**: 기능별 폴더. 공통은 `services/`, `data/`에만.
- **Repository 경유 저장**: UI·컨트롤러는 Hive를 직접 건드리지 않음. 단일 창구 `RetrospectRepository`.
- **Service 경유 외부 호출**: STT/TTS/LLM/네트워크 상태/오디오 세션 모두 Service. 테스트 시 쉽게 교체.
- **상태 머신 = StateNotifier + sealed state**: 통화 화면의 SSOT은 `CallController`. 화면은 렌더만, 전이는 이벤트로만.
- **Result<T, AppError>**: 서비스 레이어 공개 메서드는 예외 throw 대신 `Result` 반환(단, `Future<Result>`). 컨트롤러가 분기 책임.

## 4. 서비스 인터페이스 계약 (Dart 시그니처)

### 4.1 SttService
```dart
abstract class SttService {
  Future<bool> initialize();          // 권한 확인 포함
  Future<void> startListening({
    Duration listenFor = const Duration(seconds: 30),
    Duration pauseFor = const Duration(milliseconds: 1500),
    Locale locale = const Locale('ko', 'KR'),
  });
  Future<void> stopListening();
  Future<void> cancel();
  Stream<String> get partialResults; // UI에 자막 보조로 표시 가능
  Stream<String> get finalResults;   // 확정 텍스트
  Stream<SttError> get errors;
  bool get isListening;
}

enum SttErrorKind { permissionDenied, notAvailable, timeout, networkIssue, unknown }
class SttError { final SttErrorKind kind; final String message; }
```

### 4.2 TtsService
```dart
abstract class TtsService {
  Future<bool> initialize({String language = 'ko-KR'});
  Future<void> speak(String text);    // 내부적으로 이전 발화 cancel
  Future<void> stop();
  Future<List<String>> availableVoices();
  Stream<TtsEvent> get events;        // start / complete / cancel / error
  bool get isSpeaking;
}

enum TtsEventKind { start, complete, cancel, error }
class TtsEvent { final TtsEventKind kind; final String? message; }
```

### 4.3 LlmService
```dart
abstract class LlmService {
  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  });

  Future<Result<Summary, LlmError>> summarize(List<Message> history);
}

class Message { final String role; final String content; } // role: system|user|assistant
class Summary { final String summary; final List<String> keywords; final String mood; }

sealed class LlmError {}
class LlmTimeout extends LlmError {}
class LlmRateLimited extends LlmError { final Duration retryAfter; }
class LlmServerError extends LlmError { final int status; }
class LlmUnauthorized extends LlmError {}
class LlmBadResponse extends LlmError { final String raw; }  // JSON 파싱 실패
class LlmNetwork extends LlmError { final Object cause; }
class LlmUnknown extends LlmError { final Object cause; }
```

### 4.4 RetrospectRepository
```dart
abstract class RetrospectRepository {
  Future<void> init();                       // Hive 박스 오픈, 마이그레이션
  Stream<List<Retrospect>> watchAll();       // createdAt desc, 반응형
  Future<List<Retrospect>> getAll();
  Future<Retrospect?> getById(String id);
  Future<void> save(Retrospect r);
  Future<void> delete(String id);
  Future<void> clearAll();                   // 디버그/개발용

  // 내부 전용: 마이그레이션
  Future<void> migrateIfNeeded();
}

class RepositoryException implements Exception { final String message; final Object? cause; }
```

### 4.5 AudioSessionService
```dart
abstract class AudioSessionService {
  Future<void> configureForTts();      // 이어피스/스피커 라우팅
  Future<void> configureForStt();      // 녹음 허용 카테고리
  Stream<InterruptionEvent> get interruptions;
}

enum InterruptionKind { began, ended }
class InterruptionEvent { final InterruptionKind kind; final bool shouldResume; }
```

### 4.6 ConnectivityService
```dart
abstract class ConnectivityService {
  Stream<bool> get isOnline;
  Future<bool> currentlyOnline();
}
```

## 5. 의존성 주입 (Riverpod Provider)

### 5.1 글로벌 (앱 수명 동안 유지)
- `retrospectRepositoryProvider` → Future-init singleton
- `sttServiceProvider`, `ttsServiceProvider`, `llmServiceProvider`
- `audioSessionServiceProvider`, `connectivityServiceProvider`
- `retrospectListProvider` (StreamProvider) → `watchAll()` 구독
- `loggerProvider` → `AppLogger` (debug면 콘솔, release면 no-op)

### 5.2 화면 로컬
- `callControllerProvider` → `StateNotifierProvider.autoDispose.family<CallController, CallState, CallParams>`
  - `autoDispose`: 화면 이탈 시 리소스(타이머·구독) 해제
  - `family`: 옵션(예: 테스트용 목업 플래그) 주입용
- `summaryControllerProvider` → `StateNotifierProvider.autoDispose<…, SummaryState>`

## 6. 데이터 흐름 (시퀀스 다이어그램)

### 6.1 통화 한 사이클 (AI → 사용자 → AI 왕복 1회)
```
User  CallScreen  CallController  Tts  Stt  Audio  Llm
 │         │            │          │    │     │     │
 │ 탭 시작  │            │          │    │     │     │
 │────────▶│            │          │    │     │     │
 │         │ startCall  │          │    │     │     │
 │         │───────────▶│          │    │     │     │
 │         │            │ config   │    │     │     │
 │         │            │────────────────────▶│     │
 │         │            │ reply(history[])    │     │
 │         │            │──────────────────────────▶│
 │         │            │       answerText        │
 │         │            │◀──────────────────────────│
 │         │            │ speak(text)           │   │
 │         │            │────────▶│             │   │
 │         │ state=aiSp │         │ [재생]       │   │
 │         │◀───────────│         │             │   │
 │         │            │ event.complete        │   │
 │         │            │◀─────────│            │   │
 │         │            │ config STT│           │   │
 │         │            │────────────────▶│     │   │
 │         │            │ start listen │      │   │
 │         │            │───────────────▶│     │   │
 │         │ state=list │               │     │   │
 │         │◀───────────│               │     │   │
 │ 발화 종료 (1.5s 정적) │               │     │   │
 │         │            │ finalResult   │     │   │
 │         │            │◀──────────────│     │   │
 │         │ state=thin │               │     │   │
 │         │◀───────────│               │     │   │
 │         │            │ reply(history+newTurn)   │
 │         │            │──────────────────────────▶│
 │         │            │        answerText        │
 │         │            │◀──────────────────────────│
 │         │            │ (루프 반복)                │
```

### 6.2 종료 & 요약
```
User  CallScreen  CallController  Llm  Repository  SummaryScreen
 │         │            │         │         │            │
 │ 종료 탭  │            │         │         │            │
 │────────▶│ endCall    │         │         │            │
 │         │───────────▶│         │         │            │
 │         │            │ stop tts/stt      │            │
 │         │ state=summ │         │         │            │
 │         │◀───────────│         │         │            │
 │         │            │ summarize(history)│            │
 │         │            │────────▶│         │            │
 │         │            │  Summary│         │            │
 │         │            │◀────────│         │            │
 │         │            │ navigate to Summary (pending)  │
 │         │            │────────────────────────────────▶│
 │         │            │                             [표시]
 │         │            │                              │
 │ 저장 탭                                              │
 │────────────────────────────────────────────────────▶│
 │                                 save(retrospect)    │
 │                                 ◀───────────────────│
 │                                 [Hive put]          │
 │                 [pop to Home]                       │
```

### 6.3 에러 복구 (LLM 타임아웃)
```
CallController  Llm
      │          │
      │ reply(.) │
      │─────────▶│   (10s 대기)
      │  Timeout │
      │◀─────────│
      │ retry 1회 │
      │─────────▶│
      │  Success │
      │◀─────────│
      │ (정상 흐름 복귀)
```
재시도 2회까지도 실패 시 → 토스트 + `state = listening(prev)` 복귀. 대화 히스토리는 **실패 턴 롤백**.

## 7. 상태 머신 (CallController)

### 7.1 상태 정의
```dart
sealed class CallState {
  final Duration elapsed;
  final List<Message> history;
  final int silenceAccumMs;   // 누적 침묵(ms) — 침묵 정책에 사용
}
class Idle extends CallState {}
class Starting extends CallState { final int countdown; }       // 3·2·1 카운트다운 (PRD M04)
class AiSpeaking extends CallState { final String text; }
class Listening extends CallState { final bool firstTurn; }     // firstTurn이면 더 관대한 침묵 허용
class Transcribing extends CallState { final String partial; }
class Thinking extends CallState { final int retryCount; }
class Paused extends CallState { final CallState before; final PauseReason reason; }
class ConfirmingEnd extends CallState { final CallState before; } // <30s 종료 시 (PRD M14)
class Summarizing extends CallState {}
class Done extends CallState { final Retrospect? draft; }
class Fatal extends CallState { final AppError error; }

enum PauseReason { interruption, backgrounded, crisis }
```

### 7.2 전이표 (모든 이벤트 포함)
범례: `—`는 의도적으로 무시, `∅`는 애초에 발생 불가(방어 로직만 유지).

| 현재 상태 | 이벤트 | 다음 상태 | 부수 효과 |
|-----------|--------|-----------|-----------|
| Idle | `start` | Starting(3) | Wakelock.enable, 타이머 시작(paused), 카운트다운 틱 300ms |
| Idle | `netOffline` | Idle | 토스트 "오프라인" |
| Starting(n>0) | `tick` | Starting(n-1) | 카운트다운 숫자 업데이트 |
| Starting(0) | `tick` | AiSpeaking(firstQ) | 시간대·되돌아오기 기반 첫 질문 결정, TTS.speak, 타이머 start |
| Starting | `userCancel` | Done(null) | Wakelock.disable, pop |
| AiSpeaking | `ttsComplete` | Listening(firstTurn) | Audio.configForStt, STT.start, 햅틱 lightImpact, 스크린리더 "말할 차례예요" |
| AiSpeaking | `ttsError` | Listening | 텍스트를 자막으로 표시 후 즉시 STT.start |
| AiSpeaking | `interruptionBegan` | Paused(AiSpeaking, interruption) | TTS.stop |
| AiSpeaking | `backgrounded` | Paused(AiSpeaking, backgrounded) | TTS.stop, 타이머 정지 |
| AiSpeaking | `userEnd` | (ConfirmingEnd if elapsed<30s else Summarizing) | TTS.stop |
| AiSpeaking | `netOffline` | AiSpeaking | — (이미 생성된 음성 재생 중이라 영향 없음) |
| Listening | `sttPartial(t)` | Transcribing(t) | UI 자막 업데이트 (하단 흐린 캡션) |
| Listening | `sttFinal(t, nonEmpty)` | Thinking(0) | 히스토리에 user Turn 추가, LLM.reply, silenceAccum=0 |
| Listening | `sttEmpty` | Listening | silenceAccum += elapsed since listen start, §24.2 침묵 정책 적용 |
| Listening | `silence(4s, firstTurn=false or soft)` | AiSpeaking("천천히 말해도 괜찮아") | 한 번만, TTS.speak |
| Listening | `silence(8s)` | AiSpeaking("다음에 말할 준비 되면 얘기해줘") | 한 번만 |
| Listening | `silence(15s)` | ConfirmingEnd(silence) | 바텀시트 "오늘은 이쯤 할까?" |
| Listening | `sttError(permission)` | Fatal(Permission) | 권한 안내 다이얼로그 |
| Listening | `sttError(timeout)` | AiSpeaking(재질문) | 동일 |
| Listening | `interruptionBegan` | Paused(Listening, interruption) | STT.cancel |
| Listening | `backgrounded` | Paused(Listening, backgrounded) | STT.cancel, 타이머 정지 |
| Listening | `userEnd` | (ConfirmingEnd if elapsed<30s else Summarizing) | STT.cancel |
| Listening | `crisisDetected` | Paused(Listening, crisis) | STT.cancel, 고정 안내 TTS 발화, AI는 이후 질문 금지 플래그 |
| Transcribing | `sttFinal` | Thinking(0) | 동일 |
| Transcribing | `sttError` | Listening | 재시도 |
| Thinking | `llmSuccess(t)` | AiSpeaking(t) | history+=assistant, elapsed 체크 → 2:30↑ closing=true |
| Thinking | `llmTimeout` & retry<2 | Thinking(n+1) | 지수 백오프(0.5s, 1s), 재호출 |
| Thinking | `llmTimeout` & retry>=2 | Listening | 토스트, 마지막 user 턴 유지 |
| Thinking | `llmServer5xx` | Thinking(n+1) | 백오프 재시도 2회 |
| Thinking | `llmRateLimited(ra)` | Thinking(n+1) | ra만큼 대기 후 재시도 1회 |
| Thinking | `llmUnauthorized` | Fatal(Auth) | 통화 종료, 요약 스킵 |
| Thinking | `llmBadResponse` | Thinking(n+1) | 프롬프트 단순화 후 재시도 1회 |
| Thinking | `llmNetwork` | Listening | 토스트 "연결 불안정", 재시도 버튼 |
| Thinking | `userEnd` | (ConfirmingEnd if elapsed<30s else Summarizing) | 현재 호출 취소, 마지막 assistant 없이 진행 |
| Thinking | `interruptionBegan` | Paused(Thinking, interruption) | 호출 유지(취소하지 않음), 타이머 정지 |
| Paused(prev, interruption) | `interruptionEnded` | AwaitingUser(prev) | 다이얼로그 "잠깐 멈췄어. 이어갈까?" |
| Paused(prev, backgrounded) | `foregrounded` (≤10min) | AwaitingUser(prev) | 다이얼로그 동일 |
| Paused(prev, backgrounded) | `foregrounded` (>10min) | Done(draft=empty) | 세션 폐기, 홈 복귀 |
| Paused(prev, crisis) | `ttsComplete` (안내 발화 끝) | Listening(crisisMode) | AI 질문 금지 플래그 유지, 사용자 발언 수신만 |
| Paused(prev, *) | `userEnd` | (ConfirmingEnd if <30s else Summarizing) | — |
| Paused(prev, *) | `userContinue` | prev | 이전 상태 복원 (Listening부터) |
| Paused(prev, *) | `userDiscard` | Done(null) | 세션 폐기 |
| ConfirmingEnd(prev) | `userContinue` | prev | 바텀시트 닫기 |
| ConfirmingEnd(prev) | `userConfirmEnd` | Summarizing | — |
| Summarizing | `summaryOk(s)` | Done(draft=s) | 요약 화면 이동 |
| Summarizing | `summaryFail` | Done(draft=null) | 요약 없이 저장 옵션 |
| Summarizing | `turnsTooFew` | Done(draft=empty) | "기록할 내용 없음" 처리 |
| Done | — | — | Wakelock.disable, 소멸 |
| Fatal | — | — | Wakelock.disable, 다이얼로그 표출 후 소멸 |

### 7.3 테스트 기반
- 위 표의 모든 행을 **각 1개 단위 테스트**로 작성. `call_controller_test.dart`에 상태 전이 48개 이상 커버.
- Fake STT/TTS/LLM 주입.

## 8. 타임아웃 · 재시도 · 백오프

| 작업 | 타임아웃 | 재시도 | 백오프 | 실패 시 |
|------|----------|--------|--------|---------|
| LLM reply | 10s | 2회 | 0.5s → 1s | Listening 복귀 + 토스트 |
| LLM summarize | 15s | 1회 | 1s | 요약 없이 저장 옵션 |
| STT listen | 30s `listenFor` | — | — | 재질문 |
| STT 무음 | 1.5s `pauseFor` | — | — | final 커밋 |
| TTS speak | 자체 타임아웃 20s | — | — | 자막 표시 후 STT 전환 |
| Hive write | 5s (wrap) | 1회 | 즉시 | 토스트 "저장 실패" + 재시도 버튼 |
| Permission 요청 | OS 기본 | — | — | 재요청 안내 |

지수 백오프 공식: `delay = base * 2^n + jitter(±20%)`, 여기서 base=0.5s, n=재시도 인덱스.

## 9. 오디오 세션 & 인터럽션

### 9.1 iOS (`AVAudioSession`)
- TTS 전용: category `playback`, mode `spokenAudio`, options `[.duckOthers]`
- STT 전용: category `playAndRecord`, mode `measurement`, options `[.defaultToSpeaker, .allowBluetooth]`
- 전이 시점: TTS→STT 직전 재구성, STT→TTS 직전 재구성
- 인터럽션 구독: `AVAudioSession.interruptionNotification`
  - `began` → `interruptionBegan` 이벤트 디스패치
  - `ended` with `shouldResume=true` → `interruptionEnded` 이벤트

### 9.2 Android
- `AudioManager.requestAudioFocus(AUDIOFOCUS_GAIN_TRANSIENT, STREAM_MUSIC)` TTS 시작 시
- 포커스 상실(`AUDIOFOCUS_LOSS_TRANSIENT`) → `interruptionBegan`
- 포커스 재획득 → `interruptionEnded`
- Android 12+ `MANAGE_EXTERNAL_STORAGE` 등 과도한 권한 요구 금지

### 9.3 라우트 변경
- 블루투스 이어폰 연결/해제 → `routeChange` 로그만, 통화는 계속.
- 이어폰 언플러그 중 재생은 iOS 기본 정책을 따른다 (TTS 유지).

## 10. 앱 라이프사이클

| 상태 | 감지 | 동작 |
|------|------|------|
| `resumed` | WidgetsBindingObserver | Paused면 안내 다이얼로그 노출 |
| `inactive` | 동일 | 통화 중이면 Paused로 전이 |
| `paused` | 동일 | STT/TTS 중단, 타이머 정지, 진행 중 LLM 호출은 유지(완료시 반영) |
| `detached` | 동일 | 진행 중 통화 폐기 (저장 안 함) |
| `hidden` (iOS 17+) | observer | `paused`와 동일 취급 |

복귀 시 다이얼로그:
- **이어가기**: 마지막 상태로 복원 (TTS는 재생 안 됨, Listening부터)
- **처음부터**: 새 세션 시작 (현재 히스토리 폐기 확인)
- **종료**: 요약 단계로 이동 (턴 2개 이상이면)

## 11. 오케스트레이션 주의점

### 11.1 TTS ↔ STT echo 방지
- **원칙**: TTS 재생 중엔 절대 STT를 시작하지 않는다.
- **실현**: `CallController`는 `ttsComplete` 이벤트로만 `Listening` 전이.
- `speech_to_text` 자체가 echo cancellation을 어느 정도 하지만 신뢰하지 않는다.

### 11.2 마이크 상태 UI 동기화
- `sttPartial` 스트림은 UI 자막만 갱신, 히스토리엔 반영 안 함.
- `sttFinal`만이 진짜 확정.

### 11.3 다른 앱 오디오와의 공존
- 음악 재생 중 통화 시작: iOS `duckOthers`로 볼륨 덕킹 → 통화 종료 시 자동 복귀.

## 12. LLM 호출 상세 규약

### 12.1 대화 호출
```
POST https://api.openai.com/v1/chat/completions
Authorization: Bearer ${OPENAI_API_KEY}
Content-Type: application/json

{
  "model": "gpt-4o-mini",
  "temperature": 0.8,
  "max_tokens": 120,
  "messages": [
    { "role": "system", "content": "<prompt.buildSystem(elapsed, closing)>" },
    { "role": "assistant", "content": "오늘 하루 어땠어?" },
    { "role": "user", "content": "..." }
  ]
}
```

#### System Prompt Builder
```
너는 사용자의 친한 친구야. 하루 회고를 돕는다.
규칙:
- 한국어 반말. 공감 먼저, 그 다음 꼬리질문 1개.
- 한 번에 1~2문장. 절대 3문장 넘지 마.
- 판단·충고 금지. 그냥 들어주고 더 깊게 물어봐.
- 위기(자해·자살·폭력) 신호가 보이면 질문을 멈추고 "지금 많이 힘든 것 같아. 전문 상담이 필요할 수도 있어"라고만 말해.
현재 경과: {elapsed.inSeconds}초.
{if closing: "마무리 단계야. 하루를 정리하는 발언과 인사로 천천히 끝내."}
```

#### 히스토리 관리
- 전송하는 히스토리는 **최근 10턴** (system + 최근 9 왕복).
- 10턴을 넘기면 오래된 것부터 드롭. 요약 시엔 전체 전송.

### 12.2 요약 호출
```
POST /v1/chat/completions
{
  "model": "gpt-4o-mini",
  "temperature": 0.3,
  "max_tokens": 400,
  "response_format": { "type": "json_object" },
  "messages": [
    { "role": "system", "content": "<summary prompt>" },
    { "role": "user", "content": "<전체 대화 JSON>" }
  ]
}
```

#### Summary Prompt
```
아래 대화를 분석해 JSON만 반환해.
스키마: { "summary": string, "keywords": string[3], "mood": string(이모지 1개) }
- summary: 3~5문장, 존댓말, 사용자 관점("오늘은 …했다" 톤).
- keywords: 명사형 한국어 3개.
- mood: 대화 전반의 감정을 이모지 1개로.
다른 텍스트 금지. JSON만.
```

### 12.3 응답 파싱
1. HTTP 200 검증 → 아니면 에러 분기 (§8, §7.2)
2. `choices[0].message.content` 추출
3. 요약 호출: `jsonDecode` → 스키마 검증(`summary` non-empty, `keywords.length==3`, `mood.length<=4 UTF-8 code units`) → 실패 시 `LlmBadResponse`
4. 대화 호출: 그대로 반환 (trim, 3문장 초과 시 끝부분 컷오프 — 방어)

## 13. 저장 스키마 & 마이그레이션

### 13.1 모델
```dart
@HiveType(typeId: 0)
class Retrospect {
  @HiveField(0) String id;
  @HiveField(1) DateTime createdAt;
  @HiveField(2) int durationSec;
  @HiveField(3) List<Turn> turns;
  @HiveField(4) String summary;           // 빈 문자열 허용 (요약 실패 시)
  @HiveField(5) List<String> keywords;    // 비어있을 수 있음
  @HiveField(6) String mood;              // 빈 문자열 허용
  @HiveField(7) int schemaVersion;        // 현재 1
}

@HiveType(typeId: 1)
class Turn {
  @HiveField(0) String speaker;           // 'user' | 'ai'
  @HiveField(1) String text;
  @HiveField(2) DateTime at;
}
```

### 13.2 박스
- 이름: `retrospects_v1`
- 버전: 메타 박스 `app_meta`에 `hiveSchemaVersion=1` 기록.

### 13.3 마이그레이션 정책
- 앱 시작 시 `RetrospectRepository.migrateIfNeeded()`:
  1. `app_meta.hiveSchemaVersion` 읽기
  2. 현재 상수와 비교
  3. 낮으면 단계별 마이그레이터 실행 (MVP엔 없음, 훅만)
  4. 실패 시 `retrospects_v1` → `retrospects_v1_backup_<ts>`로 rename 후 새 박스 생성, 로그 기록, 사용자에게 1회 토스트

### 13.4 인덱싱
- `watchAll()`은 메모리에서 `createdAt` desc 정렬 (MVP 규모 <400건, 비용 무시 가능).

## 14. 에러 처리 정책

### 14.1 분류
| 분류 | 복구 가능 | UI 표출 |
|------|-----------|---------|
| Recoverable | 예 | 인라인 토스트, 통화 유지 |
| Degraded | 부분적 | 토스트 + 기능 일부 차단 (예: 요약 실패 시 원문만) |
| Fatal | 아니요 | 다이얼로그 + 통화 종료 |

### 14.2 에러 → UI 매핑 (핵심)
| 에러 | 종류 | UI |
|------|------|----|
| STT 권한 없음 | Fatal | 다이얼로그 → 권한 화면 |
| STT 네트워크(Android 온라인 STT) | Degraded | 토스트 + 재시도 |
| TTS 엔진 없음 | Degraded | 자막 + 설정 딥링크 안내 |
| LLM Timeout/5xx (재시도 후에도) | Recoverable | 토스트 + 재시도 버튼 |
| LLM 401 | Fatal | "앱 설정 오류" 다이얼로그, 종료 |
| Hive 쓰기 실패 | Recoverable | 토스트 + 재시도 |
| Hive 박스 손상 | Degraded (최초 1회) | 토스트 "일부 기록 손상, 복구 실패 시 새로 시작" |
| 오프라인 (통화 시작 시) | Recoverable | CTA 비활성화 + 안내 |
| 오프라인 (통화 중) | Recoverable | 토스트 |

### 14.3 Logger 규칙
- 레벨: `debug` / `info` / `warn` / `error`
- release 빌드: `warn`/`error`만, 그마저도 콘솔 대신 `dart:developer.log` (스토어 제출엔 무해)
- **절대 출력 금지**: user turn 원문, assistant 원문, OpenAI 응답 원문
- 허용: 호출 ID(uuid), status code, 에러 코드, 소요 시간 ms, 턴 수

## 15. 관측성 (MVP 수준)
- 외부 크래시 리포터 미도입 (ADR-011).
- `AppLogger`에 모든 서비스 호출 시간 기록.
- 개발 중엔 `debug` 빌드에서 로그 콘솔 확인 + Flutter DevTools Timeline으로 프레임 체크.

## 16. 접근성 (A11y)

### 16.1 시멘틱
- 모든 버튼: `Semantics(label: "오늘 통화 시작", button: true, …)`
- 통화 상태 변화 시 `SemanticsService.announce("듣고 있어요", TextDirection.ltr)` — 스크린 리더 사용자용.
- 경과시간 텍스트: `liveRegion: true`

### 16.2 크기
- 텍스트: `MediaQuery.textScaleFactor` 상한 1.3 강제(`TextScaler.linear(min(sf, 1.3))`), 그 이상은 무시 (레이아웃 보호).
- 터치 영역: 최소 44×44dp. 홈 리스트 타일은 64dp 이상.

### 16.3 대비
- `#D4D4D8` on `#0E0E10` → 12.3:1 (AAA)
- `#A1A1AA` on `#0E0E10` → 6.4:1 (AA)
- 민트 CTA 텍스트 `#0E0E10` on `#7FFFD4` → 11.0:1 (AAA)

### 16.4 햅틱
- 통화 시작: `HapticFeedback.lightImpact()`
- 종료 버튼: `HapticFeedback.mediumImpact()`
- 에러: `HapticFeedback.heavyImpact()` (드물게)

## 17. 국제화 (미래 대비)
- MVP는 한국어만 노출.
- 모든 사용자 대면 문자열은 `lib/l10n/strings_ko.arb`에 모으고 `intl` 파이프라인으로 접근.
- 시스템 로케일 무시, `const Locale('ko', 'KR')` 강제.
- 추가 언어는 ARB 파일 추가만으로 가능.

## 18. 빌드 / 환경 분리

### 18.1 플레이버
- `dev` — 로그 전체 출력, 목업 LLM 토글 가능
- `prod` — release, 로그 최소화

### 18.2 dart-define
```
flutter run --dart-define=FLAVOR=dev --dart-define=OPENAI_MODEL=gpt-4o-mini
```
- `.env` 파일과 dart-define을 **병행**. dart-define은 배포 빌드 시 CI에서 주입.

### 18.3 `.env` 파일 예
```
OPENAI_API_KEY=sk-...
OPENAI_MODEL=gpt-4o-mini
```
`.gitignore`에 반드시 포함. CI에선 secret 스토어에서 주입.

## 19. 테스트 전략

| 레이어 | 도구 | 커버리지 목표 | 필수 항목 |
|--------|------|---------------|-----------|
| Repository | `flutter_test` + Hive testPath | 90% | save/getAll/watch/delete, 마이그레이션 |
| LlmService | `flutter_test` + http mock | 80% | 요약 JSON 파싱, 에러 매핑 (timeout/401/429/5xx/bad response) |
| CallController | `flutter_test` | 상태 전이 100% | §7.2 테이블의 모든 행 |
| SttService / TtsService | 플랫폼 의존이라 어댑터 경계만 테스트 | — | 이벤트 스트림 매핑 |
| 위젯 | `flutter_test` + golden (옵션) | 핵심 화면만 | HomeScreen empty/loaded, SummaryScreen 로딩/성공/실패 |
| 통합 | `integration_test` (실기기) | 1개 | 골든 패스 1회 |
| 수동 QA | 체크리스트 | — | PRD §13 DoD + §10 엣지 E01–E28 |

## 20. 성능 목표 (재확인)
PRD §9.1의 지표를 구현 기준으로 재명시. 초기 프로파일링 대상:
- 앱 콜드 스타트: Hive init ≤ 300ms, dotenv ≤ 20ms, 첫 프레임 ≤ 800ms
- 홈 리스트: 50건 렌더 ≤ 300ms (`ListView.builder` 고정 높이)
- TTS 첫 음성: `speak` 호출 후 600ms 이내 재생 시작 (OS 의존, 계측만)
- LLM 왕복: p50 2.5s 내외(gpt-4o-mini 기준, 네트워크 정상)
- 메모리: 통화 중 200MB 이내 (히스토리 10턴 제한 덕)

## 21. 보안 체크리스트
- [ ] OpenAI 키를 소스·스크린샷·로그·이슈·PR 본문에 절대 노출하지 않는다
- [ ] `.env`, `*.p12`, `GoogleService-Info.plist` 등 민감 파일 커밋 금지 (pre-commit 훅 권장)
- [ ] 모든 HTTP는 `https://` 강제
- [ ] 인증서 핀닝 — MVP 미적용, ADR-005 전환 시 재검토
- [ ] Hive 암호화 — MVP 미적용, ADR-016 전환 시 `HiveAesCipher` 키는 keychain/keystore 보관
- [ ] 로그에 사용자 발화 원문/LLM 응답 원문 출력 금지 (테스트 포함)
- [ ] 크래시 스택에 토큰/키가 새지 않도록 필터링

## 22. CI/CD 개요 (MVP 범위)
- CI(예: GitHub Actions) 잡:
  - `flutter pub get`
  - `flutter analyze` (실패 시 차단)
  - `flutter test` (실패 시 차단)
  - (선택) `dart format --set-exit-if-changed .`
- 릴리즈 빌드는 수동 트리거, secrets는 repo settings.
- 코드 리뷰 규약: 최소 1명 승인 + CI 녹색.

## 24. UX 구현 정책 (PRD UX 섹션 → 코드 정책)

PRD의 UX 원칙·모먼트가 구체적인 코드·상수·동작으로 결정되는 섹션.

### 24.1 시작 카운트다운 (PRD M04, ADR-021)
- `Starting` 상태에서 **정확히 1.5초** 카운트다운(3·2·1).
- 구현: `CallController`가 300ms 타이머 5회(초기 300ms + 3·2·1 각 300ms + 완료 300ms). 실제 UX 지연 체감 1.2~1.5s.
- 타이머는 `Timer.periodic(Duration(milliseconds: 300))`. 각 틱마다 숫자 감소.
- `userCancel` 이벤트는 좌상단 "취소" 버튼으로만 발생. 이 구간에서 타 이벤트 무시.
- 카운트다운 중에는 TTS·STT 초기화 병렬 수행 (완료 시점 ≤ 1.5s 보장).

### 24.2 침묵 정책 (PRD §11.1)
- **누적 침묵**은 `silenceAccumMs`로 Listening 진입 시 0, 모든 final non-empty에서 0 리셋.
- STT의 empty final / STT 중 무음 감지 이벤트는 컨트롤러에서 `silenceTimer`로 관리.
- 임계값 상수(`lib/features/call/silence_policy.dart`):
  ```dart
  const soften1 = Duration(seconds: 4);
  const soften2 = Duration(seconds: 8);
  const endProposal = Duration(seconds: 15);
  ```
- 각 임계 도달 시 상태 전이는 §7.2 표 참고.
- **예외**: `firstTurn==true`일 때 soften1을 6초로 완화 (첫 통화 어색함 배려).
- **플래그**: `softenUsed`로 각 안내는 통화당 1회만.

### 24.3 종료 확인 정책 (PRD §11.2, ADR-022)
- `ConfirmingEnd` 상태는 바텀시트로 표현. 배경 탭 = `userContinue`.
- 30s 임계는 `const endConfirmThreshold = Duration(seconds: 30)`.
- Crisis 모드에선 확인 생략 (즉시 Summarizing, 단 요약 실패·턴<2면 원문만 저장).
- "계속 말하기" 선택 시 `Listening`으로 복귀, **AI가 재발화 없음** (사용자가 이어 말하면 됨). 단 10초 이상 추가 침묵이면 §24.2 트리거.

### 24.4 오프닝 질문 셔플 (PRD M05)
- `lib/features/call/openers.dart`에 상수 풀:
  ```dart
  const timeSlots = {
    TimeSlot.morning: ['오늘 시작은 어때?', '지금 어떤 기분으로 시작해?', ...],
    TimeSlot.day: ['오늘 지금까지 어땠어?', '지금 기분은 어때?', ...],
    TimeSlot.evening: ['오늘 하루 어땠어?', '오늘 가장 마음에 남은 순간이 뭐야?', ...],
    TimeSlot.night: ['오늘도 수고했어. 하루가 어땠어?', '잠들기 전에 하고 싶은 얘기 있어?', ...],
    TimeSlot.returning3d: ['오랜만이다. 요즘 어때?', '며칠 만이네. 뭐 있었어?', ...],
    TimeSlot.returning7d: ['다시 찾아줘서 고마워. 요즘 어떻게 지냈어?', ...],
  };
  ```
- 선택 로직: 시간대 먼저 판별(§24.5) → 되돌아오기 경과일 적용 → 풀에서 랜덤. 같은 질문 2회 연속 금지 (`Hive.box(app_meta).lastOpener`로 체크).

### 24.5 시간대 판별
```dart
TimeSlot slotOf(DateTime now, {Duration? gapSinceLast}) {
  if (gapSinceLast != null && gapSinceLast.inDays >= 7) return TimeSlot.returning7d;
  if (gapSinceLast != null && gapSinceLast.inDays >= 3) return TimeSlot.returning3d;
  final h = now.hour;
  if (h >= 5 && h < 11) return TimeSlot.morning;
  if (h >= 11 && h < 18) return TimeSlot.day;
  if (h >= 18 && h < 22) return TimeSlot.evening;
  return TimeSlot.night;  // 22~04:59
}
```
- 경계값 테스트 필수 (04:59 / 05:00 / 21:59 / 22:00).
- `gapSinceLast`는 `RetrospectRepository.getAll().first?.createdAt` 기준.

### 24.6 감정 격양 & 위기 키워드 감지 (PRD M11, M12, E30, E31)
- **감정 격양**: 오디오 톤 분석 안 함(MVP). system prompt에만 규칙 주입 ("격려·위로 금지").
- **위기 키워드**: `lib/features/call/crisis_filter.dart`에 한국어 패턴 리스트(자해·자살·폭력 관련). final 텍스트 소문자 normalize → 패턴 매칭. 매칭 시 `crisisDetected` 이벤트.
- Crisis 상태에서는 AI는 고정 문구만 TTS:
  ```
  "지금 많이 힘든 것 같아. 전문 상담이 필요할 수도 있어. 혼자 해결하지 말자."
  ```
- 이후 AI는 질문 생성 중단(`crisisMode=true`), 사용자 발언만 수신. 사용자가 종료할 때까지 대기. 요약은 생성하되 키워드·mood는 빈 값 허용.
- **False positive 완화**: 매우 단순한 키워드라 오감지 가능 → 감지되면 로그 기록(마스킹) + 수동 QA로 튜닝.

### 24.7 화면 꺼짐 방지 (PRD §11.5, ADR-025)
- `CallController` 생성 시 `Wakelock.enable()`, 소멸 시 `disable()`.
- `Summarizing`·`Done`·`Fatal` 전이 시점에도 즉시 `disable()`.
- 통화 외 화면(홈·요약·상세)에선 wake lock 사용 안 함.

### 24.8 앱 라이프사이클 + 통화 폐기 타임아웃
- `Paused(backgrounded)` 진입 시 `pausedAt = DateTime.now()` 저장.
- `foregrounded` 수신 시 `diff = now - pausedAt`:
  - `diff > 10분` → 세션 폐기 → `Done(null)` → 홈 복귀.
  - `diff ≤ 10분` → 다이얼로그.
- 이 타임아웃 상수: `const bgDiscardTimeout = Duration(minutes: 10)`.

### 24.9 자막 (PRD §11.3)
- `Listening`·`Transcribing`에서 오브 하단 13sp 캡션에 partial 텍스트.
- 캡션 색: 기본 `#52525B`, final 직전 200ms `#A1A1AA`로 브릿지.
- "자막 항상 표시" 설정 활성이면 `AiSpeaking` 상태에서도 TTS 텍스트를 동일 영역에 표시 (필수).
- 설정은 `Hive.box(app_meta).captionsAlwaysOn: bool`, 기본 false.

### 24.10 마이크로 리워드 (PRD §11.8)
- 저장 직후 토스트: 하루 1회 노출 제한(연속 저장 3회 시 스킵하지 않고 항상 노출하되 문구만 바꿈 — "잘 들었어요" / "오늘도 수고했어" / "내일 또 이야기하자" 순환).
- 연속 3일 기록: 오늘 저장이 "연속 3일 기록"에 해당하면 토스트 문구 교체 (한 번만). 계산: 최근 3일(오늘 포함)에 각각 1건 이상 존재하는지.
- 연속 기록 감점·스트릭 표시는 **절대** 노출 안 함 (PRD §11.6).

### 24.11 되돌아오기 감지
- 홈 헤더 카피는 `HomeController` 초기화 시 `RetrospectRepository.getAll().first?.createdAt`으로 gap 계산, `slotOf()`와 동일 로직으로 카피 선택.
- 3일 이상 공백에선 첫 회고 저장 후 홈 상단에 "돌아와줘서 고마워" 감성 배너 1회 (토스트 대신).

### 24.12 AI 응답 2문장 클립 (PRD F1 AC)
- LLM 응답 문자열 받은 뒤 `LlmService.postprocess(text)`:
  - 공백 trim
  - 마침표/물음표/느낌표 기준 최대 2문장까지 유지, 초과분 컷오프.
  - 마지막 문장이 물음표로 끝나는지 확인 — 없으면 마지막 "."을 "?"로 대체 시도하지 않고 그대로 유지 (자연스러움 우선).
- 이 규칙은 `LlmService`의 `reply` 성공 경로에 적용. 요약에는 적용 안 함.

### 24.13 시스템 백 버튼 (Android) / 홈 제스처 (PRD M15, M26)
- `CallScreen`에 `PopScope(canPop: false, onPopInvoked: ...)` 적용.
- `canPop: false` + 종료 버튼만으로 pop 허용.
- 시스템 홈/앱 스위처는 OS가 관장 (앱이 막을 수 없음). `AppLifecycleState.paused`로 감지되므로 §24.8 정책 타짐.
- 통화가 아닌 화면(Home, Summary, Detail)에서는 기본 pop 허용.

### 24.14 저장 직후 홈 리스트 애니메이션 (PRD M18)
- 리스트는 `StreamProvider` 기반. 새 항목이 최상단에 추가되면 `AnimatedList`로 `insertItem(0)` 호출.
- 삽입 애니메이션: 높이 0 → target (280ms cubic-bezier 0.2/0/0/1), opacity 0 → 1.
- 단, 저장 직후 화면 pop 후 `postFrameCallback`에서 트리거. 깜빡임 방지.

### 24.15 오프라인 감지 및 CTA 상태
- `ConnectivityService.isOnline` Stream을 `HomeController`가 구독.
- CTA 버튼은 `isOnline==false`면 `onPressed=null` + 배경색 `#52525B`.
- 배너는 CTA 바로 아래 14sp `#A1A1AA` + 경고 아이콘.

### 24.16 코치마크 (PRD §11.10)
- 전역: `Hive.box(app_meta).coachmarks: Set<String>`.
- 홈 첫 진입: `if (!seen('home_cta')) { show말풍선(3s); markSeen('home_cta'); }`
- 통화 첫 진입 (첫 통화): 오브 근처에 "AI가 말을 끝내면 네 차례야" 1회.
- 앱 삭제 후 재설치 시 박스 소멸로 자동 초기화.

### 24.17 햅틱 트리거 지점
| 트리거 | 피드백 |
|--------|--------|
| Primary CTA 탭 (시작) | `HapticFeedback.lightImpact()` |
| `ttsComplete` → Listening 진입 | `HapticFeedback.lightImpact()` |
| 종료 버튼 탭 (즉시 또는 확인 진입) | `HapticFeedback.mediumImpact()` |
| ConfirmingEnd 확정("그만하기") | `HapticFeedback.mediumImpact()` |
| 삭제 확정 | `HapticFeedback.mediumImpact()` |
| 에러 토스트 (Fatal 제외) | `HapticFeedback.heavyImpact()` (하루 3회 상한, 메모리 카운터) |
| 리스트 타일 탭 | `HapticFeedback.selectionClick()` |

### 24.18 스크린 리더 알림 (접근성)
통화 상태 변경 시마다 `SemanticsService.announce()`:
| 상태 | 문구 |
|------|------|
| Starting | "3초 뒤 시작해요" |
| AiSpeaking | "AI가 말하고 있어요" |
| Listening | "말할 차례예요" |
| Thinking | "생각 중이에요" |
| Paused | "일시정지됐어요" |
| ConfirmingEnd | "종료할지 묻고 있어요" |
| Summarizing | "오늘을 정리 중이에요" |

중복 알림은 150ms debounce.

### 24.19 테스트: UX 타이밍
`call_controller_test.dart`에 시간 관련 테스트는 `FakeAsync`/`fake_async` 패키지로 구현:
- 카운트다운 1.5s 후 첫 발화
- 침묵 4s / 8s / 15s 각 트리거
- Paused 10분 초과 후 foregrounded → Done(null)
- 30s 종료 vs 31s 종료 분기

### 24.20 타임 상수 모음 (단일 진실 원천)
`lib/features/call/timings.dart`:
```dart
const countdownDuration = Duration(milliseconds: 1500);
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
const micRewardOnceDailyKey = 'mic_reward_last_shown';
```
모든 시간 관련 코드는 여기서 import. 하드코딩 금지.

## 25. 변경 이력
- 0.1 (2026-04-20) 초안
- 0.2 (2026-04-20) 서비스 계약·상태머신·에러 정책·접근성·테스트 전략·보안 추가
- 0.3 (2026-04-20) UX 구현 정책 §24 추가: 카운트다운·침묵·종료 확인·시간대·위기·Wakelock·코치마크·햅틱·스크린리더·타임 상수. CallState에 Starting/ConfirmingEnd/PauseReason 추가. 전이표 확장.
