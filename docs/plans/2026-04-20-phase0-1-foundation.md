# ask_me_today MVP — Phase 0+1 Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Flutter 프로젝트를 부트스트랩하고, UI를 얹기 전에 필요한 **테스트된 핵심 인프라**(`Result`/에러/로거/테마/`.env`/Hive 저장소/LLM 서비스/DI)를 완성해 실행 가능한 앱 스켈레톤을 만든다.

**Architecture:** Flutter 3.x + Dart 3, Riverpod로 상태·DI, Hive로 로컬 영속화, OpenAI `gpt-4o-mini`를 `http`로 직접 호출. `lib/features/<name>/` Feature-first 레이아웃. 서비스 경계에서 `Result<T, E>` 반환(ADR-019). 데이터/LLM/상태 로직은 TDD(테스트 선행).

**Tech Stack:** Flutter 3.x, Dart 3, flutter_riverpod, hive/hive_flutter, speech_to_text, flutter_tts, audio_session, http, flutter_dotenv, permission_handler, connectivity_plus, wakelock_plus, phosphor_flutter, uuid, intl, mocktail, fake_async, build_runner/hive_generator, Pretendard 폰트.

---

## Context

`ask_me_today`는 `docs/PRD.md`, `docs/ARCHITECTURE.md`, `docs/UI_GUIDE.md`, `docs/ADR.md`에 이미 상세 스펙이 있다. 현재 디렉토리에는 docs와 CLAUDE.md만 있고 Flutter 프로젝트는 아직 생성되지 않았다. MVP 전체는 5개 Phase(초기화·인프라·상태머신·UI·통합QA)로 5주 규모이므로 단일 plan에 담기 어렵다.

이 plan은 **Phase 0(프로젝트 초기화)** + **Phase 1(Dart 핵심 인프라, 테스트 포함)** 까지만 커버한다. 완료 시 결과물:
- `flutter run`으로 다크모드 세로 빈 화면이 실제로 뜸
- `flutter test`로 `Result`/Logger/Repository/LLM 파서·에러매핑 단위 테스트 전부 통과
- `flutter analyze` 경고 0
- `.env` 키 누출 없는 안전한 상태로 커밋됨

이후 Phase는 별도 plan 파일로 분리:
- `phase-2-call-state-machine.md`: `CallController` StateNotifier + STT/TTS/AudioSession 서비스 래퍼 + timings/openers/silence/prompt
- `phase-3-screens.md`: Permission/Home/Call/Summary/Detail 화면
- `phase-4-polish.md`: 인터럽션·백그라운드·코치마크·오프라인·접근성
- `phase-5-qa-release.md`: E01~E34 수동 QA·통합 테스트·릴리즈 체크

---

## File Structure

Phase 0+1에서 생성/수정할 파일 (공통 `lib/` 아래):

| 파일 | 책임 |
|------|------|
| `pubspec.yaml` | 의존성, 에셋, 폰트 선언 |
| `analysis_options.yaml` | 엄격 린트(`package:flutter_lints` + custom) |
| `.gitignore` | `.env`, 빌드 산출물, IDE 파일 |
| `.env.example` / `.env` | OpenAI 키 템플릿(커밋 X) |
| `ios/Runner/Info.plist` | 마이크·음성인식 권한 설명(한국어) |
| `android/app/src/main/AndroidManifest.xml` | RECORD_AUDIO, INTERNET, TTS queries |
| `assets/fonts/Pretendard-*.otf` | 4개 weight (Regular/Medium/SemiBold/Bold) |
| `lib/main.dart` | 앱 부트스트랩(`Hive.initFlutter`, dotenv, ProviderScope) |
| `lib/app.dart` | `MaterialApp`, 테마, 플레이스홀더 라우트 |
| `lib/core/result.dart` | `sealed class Result<T, E>` |
| `lib/core/errors/app_error.dart` | 공통 에러 계층(`AppError`, `LlmError`, `RepoError`) |
| `lib/core/logger.dart` | `AppLogger` (release에서 PII 마스킹) |
| `lib/core/theme.dart` | 다크 컬러 토큰 + Pretendard `TextTheme` → `ThemeData` |
| `lib/core/env.dart` | `.env` + `String.fromEnvironment` 래핑 |
| `lib/core/di.dart` | Riverpod Provider 번들 |
| `lib/core/l10n/strings_ko.arb` | 한국어 문자열(스텁) |
| `lib/data/hive_boxes.dart` | 박스명·스키마 버전 상수 |
| `lib/data/models/turn.dart` | `@HiveType(typeId:1)` |
| `lib/data/models/retrospect.dart` | `@HiveType(typeId:0)` |
| `lib/data/models/message.dart` | LLM `role`/`content` (Hive 아님) |
| `lib/data/repositories/retrospect_repository.dart` | Hive 게이트웨이 |
| `lib/services/llm_service.dart` | OpenAI `reply` + `summarize` |
| `test/core/result_test.dart` | Result 단위 테스트 |
| `test/core/logger_test.dart` | PII 마스킹 테스트 |
| `test/data/retrospect_repository_test.dart` | CRUD + 마이그레이션 |
| `test/services/llm_service_test.dart` | JSON 파싱 + 에러 매핑 |
| `test/smoke_test.dart` | 앱이 MaterialApp 빌드하는지 |

**Phase 0+1 밖(다른 plan에서 처리):** `features/**`, `lib/features/call/timings.dart`, STT/TTS/AudioSession/Connectivity/Permission 서비스 래퍼, 실제 화면.

---

## Phase 0 — 프로젝트 부트스트랩

### Task 1: Flutter 프로젝트 생성 + 세로·다크 고정

**Files:**
- Create: `pubspec.yaml` (자동), `lib/main.dart` (자동 후 덮어씀), iOS/Android 스캐폴드

- [ ] **Step 1: `flutter create` 실행**

디렉토리가 `/Users/nain-won/Documents/03.프로젝트/01.개인/ask_me_today`인 상태에서 기존 `docs/`, `CLAUDE.md`를 보존해야 한다. `flutter create .`는 현재 디렉토리에 프로젝트를 만든다.

```bash
flutter create \
  --org com.skdlsdnjs.devlog \
  --project-name ask_me_today \
  --platforms=ios,android \
  --description "하루를 말로 회고하는 앱" \
  .
```

Expected: `Wrote N files.` + `ios/`, `android/`, `lib/main.dart`, `pubspec.yaml` 생성.

- [ ] **Step 2: 세로·다크 고정 스켈레톤으로 `lib/main.dart` 교체**

```dart
// 앱 진입점. Hive·dotenv 초기화와 ProviderScope 장착만 한다.
// 실제 위젯 트리는 app.dart에서 구성한다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  runApp(const _Placeholder());
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: const Scaffold(
        backgroundColor: Color(0xFF0E0E10),
        body: Center(
          child: Text('ask_me_today', style: TextStyle(color: Color(0xFFF4F4F5))),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: 실행으로 부트 확인**

```bash
flutter run -d <device_or_simulator>
```

Expected: 다크 배경에 "ask_me_today" 텍스트. 프로세스는 정상 부팅, 핫리로드 가능.

- [ ] **Step 4: 커밋**

```bash
git add pubspec.yaml pubspec.lock .metadata analysis_options.yaml lib/ ios/ android/ test/
git commit -m "chore: scaffold flutter project with portrait+dark lock"
```

---

### Task 2: pubspec.yaml 의존성 확정

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: `pubspec.yaml` 교체**

```yaml
name: ask_me_today
description: "하루를 말로 회고하는 앱"
publish_to: "none"
version: 0.1.0+1

environment:
  sdk: ">=3.3.0 <4.0.0"
  flutter: ">=3.22.0"

dependencies:
  flutter:
    sdk: flutter

  # 상태 관리·DI
  flutter_riverpod: ^2.5.1

  # 로컬 저장
  hive: ^2.2.3
  hive_flutter: ^1.1.0

  # 음성 I/O
  speech_to_text: ^6.6.0
  flutter_tts: ^4.0.2
  audio_session: ^0.1.21

  # 네트워크
  http: ^1.2.1

  # 환경 변수
  flutter_dotenv: ^5.1.0

  # 시스템
  permission_handler: ^11.3.1
  connectivity_plus: ^6.0.3
  wakelock_plus: ^1.2.5

  # UI
  phosphor_flutter: ^2.1.0

  # 유틸
  uuid: ^4.4.0
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter

  flutter_lints: ^4.0.0
  mocktail: ^1.0.4
  fake_async: ^1.3.1

  build_runner: ^2.4.11
  hive_generator: ^2.0.1

flutter:
  uses-material-design: true

  assets:
    - .env
    - assets/images/

  fonts:
    - family: Pretendard
      fonts:
        - asset: assets/fonts/Pretendard-Regular.otf
          weight: 400
        - asset: assets/fonts/Pretendard-Medium.otf
          weight: 500
        - asset: assets/fonts/Pretendard-SemiBold.otf
          weight: 600
        - asset: assets/fonts/Pretendard-Bold.otf
          weight: 700
```

- [ ] **Step 2: `pub get` 실행**

```bash
flutter pub get
```

Expected: `Got dependencies!`. 실패 시 버전 충돌 메시지를 참고해 minor 버전 조정.

- [ ] **Step 3: 커밋**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "chore: pin mvp dependencies (riverpod, hive, stt/tts, http)"
```

---

### Task 3: analysis_options.yaml (엄격 린트)

**Files:**
- Modify: `analysis_options.yaml`

- [ ] **Step 1: 덮어쓰기**

```yaml
include: package:flutter_lints/flutter.yaml

analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
  errors:
    invalid_annotation_target: ignore
  exclude:
    - "**/*.g.dart"
    - "**/*.freezed.dart"
    - "build/**"

linter:
  rules:
    always_declare_return_types: true
    avoid_print: true
    prefer_const_constructors: true
    prefer_const_constructors_in_immutables: true
    prefer_const_declarations: true
    prefer_final_locals: true
    prefer_final_in_for_each: true
    sort_constructors_first: true
    sort_child_properties_last: true
    unawaited_futures: true
    use_super_parameters: true
    public_member_api_docs: false
```

- [ ] **Step 2: analyze 통과 확인**

```bash
flutter analyze
```

Expected: `No issues found!` (또는 `main.dart`의 private class 사용에 대한 경고 0).

- [ ] **Step 3: 커밋**

```bash
git add analysis_options.yaml
git commit -m "chore: enable strict analyzer + lints"
```

---

### Task 4: .gitignore + .env 스캐폴드

**Files:**
- Modify: `.gitignore`
- Create: `.env.example`, `.env`

- [ ] **Step 1: `.gitignore`에 추가**

기존 `.gitignore` 끝에 아래를 **append**.

```gitignore

# --- ask_me_today ---
.env
*.env.local
.env.*.local

# 서명 키
*.p12
*.keystore
android/key.properties
ios/Runner/GoogleService-Info.plist

# macOS
.DS_Store

# IDE
.idea/
.vscode/
*.iml
```

- [ ] **Step 2: `.env.example` 작성**

```env
# OpenAI (MVP 한정: 클라이언트 동봉. 공식 배포 전 서버 프록시로 교체 — ADR-005)
OPENAI_API_KEY=sk-proj-REPLACE_ME
OPENAI_MODEL=gpt-4o-mini

# 기본 Flavor
FLAVOR=dev
```

- [ ] **Step 3: 로컬 `.env` 생성 (커밋 안 됨 검증)**

```bash
cp .env.example .env
git status --porcelain | grep -E "^\?\? \.env$" || echo "env tracked! abort"
```

Expected: `.env` 라인이 `?? .env`로 나오고 grep 결과가 `.env`만. 만약 아무것도 안 나오면 `.gitignore`를 다시 검토.

- [ ] **Step 4: 커밋**

```bash
git add .gitignore .env.example
git commit -m "chore: gitignore secrets + add .env.example"
```

---

### Task 5: iOS 권한 문자열 (Info.plist)

**Files:**
- Modify: `ios/Runner/Info.plist`

- [ ] **Step 1: `<dict>` 최상위에 키 추가**

`ios/Runner/Info.plist`의 최상위 `<dict>` 내부(예: `CFBundleName` 근처)에 아래를 추가한다. 기존 키들과 중복되지 않도록 주의.

```xml
<key>NSMicrophoneUsageDescription</key>
<string>하루 회고를 위해 마이크가 필요해. 음성은 기기 안에만 있어.</string>
<key>NSSpeechRecognitionUsageDescription</key>
<string>네가 한 말을 글로 바꾸려면 음성 인식이 필요해.</string>
<key>UIBackgroundModes</key>
<array>
  <string>audio</string>
</array>
```

- [ ] **Step 2: 빌드 확인**

```bash
cd ios && pod install --repo-update && cd ..
flutter build ios --no-codesign --debug
```

Expected: 빌드 성공. 실패 시 Pod/Xcode 버전 확인(Flutter 권장: Xcode 15+, CocoaPods 1.15+).

- [ ] **Step 3: 커밋**

```bash
git add ios/Runner/Info.plist ios/Podfile.lock
git commit -m "chore(ios): add mic + speech recognition permission strings"
```

---

### Task 6: Android 권한 & TTS 쿼리 (Manifest)

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`

- [ ] **Step 1: 권한·쿼리 추가**

`<manifest>` 내부, `<application>` **전**에 권한을, `<application>` **밖** `<queries>`를 배치.

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />

<queries>
  <intent>
    <action android:name="android.speech.RecognitionService" />
  </intent>
  <intent>
    <action android:name="android.intent.action.TTS_SERVICE" />
  </intent>
  <package android:name="com.google.android.tts" />
</queries>
```

- [ ] **Step 2: minSdk 26, compileSdk 34 확인**

`android/app/build.gradle` (또는 `build.gradle.kts`)에서:

```groovy
defaultConfig {
    minSdkVersion 26
    targetSdkVersion 34
    compileSdkVersion 34
}
```

- [ ] **Step 3: Android 빌드 시도**

```bash
flutter build apk --debug
```

Expected: `Running Gradle task 'assembleDebug'... Done.`

- [ ] **Step 4: 커밋**

```bash
git add android/app/src/main/AndroidManifest.xml android/app/build.gradle
git commit -m "chore(android): add record_audio + tts queries + minsdk 26"
```

---

### Task 7: Pretendard 폰트 에셋 배치

**Files:**
- Create: `assets/fonts/Pretendard-Regular.otf`, `-Medium.otf`, `-SemiBold.otf`, `-Bold.otf`
- Create: `assets/images/.gitkeep`

- [ ] **Step 1: 에셋 디렉토리 생성**

```bash
mkdir -p assets/fonts assets/images
touch assets/images/.gitkeep
```

- [ ] **Step 2: Pretendard OTF 4개 weight 다운로드 후 `assets/fonts/`에 배치**

출처: Pretendard 공식 GitHub 릴리즈(OTF 묶음). 파일명은 정확히 `Pretendard-Regular.otf`, `Pretendard-Medium.otf`, `Pretendard-SemiBold.otf`, `Pretendard-Bold.otf`로 저장(대소문자 주의).

- [ ] **Step 3: pub get 재실행 + 라이선스 커밋**

Pretendard는 OFL 라이선스. `assets/fonts/LICENSE.txt`에 라이선스 전문 저장.

```bash
flutter pub get
```

- [ ] **Step 4: 커밋**

```bash
git add assets/ pubspec.yaml
git commit -m "chore: add pretendard fonts (ofl license)"
```

---

## Phase 1 — Core Dart Infrastructure (TDD)

### Task 8: `Result<T, E>` 타입 (TDD)

**Files:**
- Create: `lib/core/result.dart`
- Test: `test/core/result_test.dart`

- [ ] **Step 1: 테스트 먼저 작성**

```dart
// test/core/result_test.dart
import 'package:ask_me_today/core/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Result', () {
    test('Ok.value와 isOk', () {
      const r = Ok<int, String>(42);
      expect(r.isOk, true);
      expect(r.isErr, false);
      expect((r as Ok<int, String>).value, 42);
    });

    test('Err.error와 isErr', () {
      const r = Err<int, String>('nope');
      expect(r.isErr, true);
      expect((r as Err<int, String>).error, 'nope');
    });

    test('map은 Ok에만 적용되고 Err은 통과', () {
      const ok = Ok<int, String>(2);
      const err = Err<int, String>('x');
      expect((ok.map((v) => v * 10) as Ok<int, String>).value, 20);
      expect((err.map((v) => v * 10) as Err<int, String>).error, 'x');
    });

    test('when 분기', () {
      const ok = Ok<int, String>(1);
      const err = Err<int, String>('e');
      expect(ok.when(ok: (v) => 'v=$v', err: (e) => 'e=$e'), 'v=1');
      expect(err.when(ok: (v) => 'v=$v', err: (e) => 'e=$e'), 'e=e');
    });
  });
}
```

- [ ] **Step 2: 테스트 실행해서 실패 확인**

```bash
flutter test test/core/result_test.dart
```

Expected: `Error: Target of URI doesn't exist: 'package:ask_me_today/core/result.dart'.` → FAIL

- [ ] **Step 3: 최소 구현 작성**

```dart
// lib/core/result.dart
//
// 서비스 경계에서 사용하는 Result 타입. 예외 throw 대신 Ok/Err을 반환한다(ADR-019).
// 예측 불가한 버그성 예외는 여전히 throw 가능.

sealed class Result<T, E> {
  const Result();

  bool get isOk => this is Ok<T, E>;
  bool get isErr => this is Err<T, E>;

  Result<U, E> map<U>(U Function(T value) f) {
    final self = this;
    if (self is Ok<T, E>) return Ok<U, E>(f(self.value));
    return Err<U, E>((self as Err<T, E>).error);
  }

  R when<R>({
    required R Function(T value) ok,
    required R Function(E error) err,
  }) {
    final self = this;
    if (self is Ok<T, E>) return ok(self.value);
    return err((self as Err<T, E>).error);
  }
}

final class Ok<T, E> extends Result<T, E> {
  const Ok(this.value);
  final T value;
}

final class Err<T, E> extends Result<T, E> {
  const Err(this.error);
  final E error;
}
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
flutter test test/core/result_test.dart
```

Expected: `+4: All tests passed!`

- [ ] **Step 5: 커밋**

```bash
git add lib/core/result.dart test/core/result_test.dart
git commit -m "feat(core): add Result<T,E> sealed type"
```

---

### Task 9: AppError 계층

**Files:**
- Create: `lib/core/errors/app_error.dart`

- [ ] **Step 1: 에러 계층 작성**

```dart
// lib/core/errors/app_error.dart
//
// 모든 에러의 최상위. 계층: AppError
//   ├─ LlmError (7종)
//   ├─ RepoError (Hive)
//   ├─ SttError
//   ├─ TtsError
//   ├─ PermissionError
//   └─ NetworkError

sealed class AppError {
  const AppError(this.message);
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// LLM 계층 에러 — ARCHITECTURE §8.1과 1:1.
sealed class LlmError extends AppError {
  const LlmError(super.message);
}

final class LlmTimeout extends LlmError {
  const LlmTimeout() : super('LLM timeout');
}

final class LlmRateLimited extends LlmError {
  const LlmRateLimited(this.retryAfter) : super('LLM rate limited');
  final Duration? retryAfter;
}

final class LlmServerError extends LlmError {
  const LlmServerError(this.status) : super('LLM server error');
  final int status;
}

final class LlmUnauthorized extends LlmError {
  const LlmUnauthorized() : super('LLM unauthorized');
}

final class LlmBadResponse extends LlmError {
  const LlmBadResponse(this.raw) : super('LLM bad response');
  final String raw;
}

final class LlmNetwork extends LlmError {
  const LlmNetwork() : super('LLM network');
}

final class LlmUnknown extends LlmError {
  const LlmUnknown(super.message);
}

/// Repository 에러.
sealed class RepoError extends AppError {
  const RepoError(super.message);
}

final class RepoWriteFailed extends RepoError {
  const RepoWriteFailed(super.message);
}

final class RepoCorrupted extends RepoError {
  const RepoCorrupted(super.message);
}

final class RepoNotFound extends RepoError {
  const RepoNotFound(super.message);
}
```

- [ ] **Step 2: analyze 통과 확인**

```bash
flutter analyze lib/core/errors/
```

Expected: `No issues found!`

- [ ] **Step 3: 커밋**

```bash
git add lib/core/errors/app_error.dart
git commit -m "feat(core): add AppError + LlmError/RepoError hierarchy"
```

---

### Task 10: `AppLogger` + PII 마스킹 (TDD)

**Files:**
- Create: `lib/core/logger.dart`
- Test: `test/core/logger_test.dart`

- [ ] **Step 1: 테스트 먼저**

```dart
// test/core/logger_test.dart
import 'package:ask_me_today/core/logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('masking', () {
    test('앞 6자만 남기고 나머지 ***', () {
      expect('오늘 회의가 길어서 힘들었어'.maskedPreview(), '오늘 회의가 ***');
    });

    test('6자 이하 원문은 그대로 (마스킹 무의미)', () {
      expect('짧다'.maskedPreview(), '짧다');
      expect('여섯글자임다'.maskedPreview(), '여섯글자임다');
    });

    test('공백 정리', () {
      expect('  hello  world  '.maskedPreview(), 'hello ***');
    });
  });

  group('AppLogger', () {
    test('debug 레벨에서 info 호출해도 throw 안 함', () {
      final log = AppLogger(level: LogLevel.debug);
      expect(() => log.info('boot'), returnsNormally);
    });

    test('level off면 아무것도 안 찍고 throw 안 함', () {
      final log = AppLogger(level: LogLevel.off);
      expect(() => log.info('x'), returnsNormally);
      expect(() => log.error('y'), returnsNormally);
    });
  });
}
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/core/logger_test.dart
```

Expected: Import not found.

- [ ] **Step 3: 구현**

```dart
// lib/core/logger.dart
//
// 앱 공통 로거. release에서는 warning 이상만, debug는 전부.
// 발화 원문·LLM 응답 원문은 직접 넘기지 말고 .maskedPreview() 확장자 사용.

import 'dart:developer' as dev;

enum LogLevel { debug, info, warning, error, off }

class AppLogger {
  AppLogger({this.level = LogLevel.info, this.tag = 'amt'});
  final LogLevel level;
  final String tag;

  void debug(String msg) => _log(LogLevel.debug, msg);
  void info(String msg) => _log(LogLevel.info, msg);
  void warning(String msg) => _log(LogLevel.warning, msg);
  void error(String msg, [Object? err, StackTrace? st]) {
    if (_enabled(LogLevel.error)) {
      dev.log(msg, name: tag, error: err, stackTrace: st);
    }
  }

  void _log(LogLevel lv, String msg) {
    if (_enabled(lv)) dev.log('[${lv.name}] $msg', name: tag);
  }

  bool _enabled(LogLevel lv) {
    if (level == LogLevel.off) return false;
    return lv.index >= level.index;
  }
}

extension MaskedPreview on String {
  /// 앞 6글자만 남기고 나머지를 *** 로 가려 로그에 남길 수 있게 한다.
  String maskedPreview() {
    final trimmed = trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.length <= 6) return trimmed;
    return '${trimmed.substring(0, 6)} ***';
  }
}
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
flutter test test/core/logger_test.dart
```

Expected: `+5: All tests passed!`

- [ ] **Step 5: 커밋**

```bash
git add lib/core/logger.dart test/core/logger_test.dart
git commit -m "feat(core): add AppLogger with PII masking extension"
```

---

### Task 11: Env 로더 (dotenv + dart-define)

**Files:**
- Create: `lib/core/env.dart`

- [ ] **Step 1: 구현**

```dart
// lib/core/env.dart
//
// 환경 변수 단일 접근점. 우선순위: dart-define > .env > 기본값.
// .env는 pubspec의 assets에 선언되어 있어 rootBundle로 로드된다.

import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  Env._();

  static Future<void> load() => dotenv.load(fileName: '.env');

  static String _read(String key, {String fallback = ''}) {
    // dart-define 우선
    const defines = <String, String>{
      'OPENAI_API_KEY': String.fromEnvironment('OPENAI_API_KEY'),
      'OPENAI_MODEL': String.fromEnvironment('OPENAI_MODEL'),
      'FLAVOR': String.fromEnvironment('FLAVOR'),
    };
    final def = defines[key];
    if (def != null && def.isNotEmpty) return def;
    return dotenv.maybeGet(key) ?? fallback;
  }

  static String get openAiKey => _read('OPENAI_API_KEY');
  static String get openAiModel => _read('OPENAI_MODEL', fallback: 'gpt-4o-mini');
  static Flavor get flavor {
    final v = _read('FLAVOR', fallback: 'dev');
    return Flavor.values.firstWhere(
      (f) => f.name == v,
      orElse: () => Flavor.dev,
    );
  }

  static bool get isDev => flavor == Flavor.dev;
}

enum Flavor { dev, prod }
```

- [ ] **Step 2: analyze 통과**

```bash
flutter analyze lib/core/env.dart
```

- [ ] **Step 3: 커밋**

```bash
git add lib/core/env.dart
git commit -m "feat(core): add Env loader (dart-define > .env)"
```

---

### Task 12: Theme — 컬러 토큰 + Typography

**Files:**
- Create: `lib/core/theme.dart`

- [ ] **Step 1: 다크 테마 구현 (UI_GUIDE 토큰 1:1)**

```dart
// lib/core/theme.dart
//
// 앱 테마. UI_GUIDE.md §3 토큰을 ThemeData로 묶는다. 라이트 모드는 지원하지 않는다.

import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const background = Color(0xFF0E0E10);
  static const surface = Color(0xFF1A1A1D);
  static const surfaceStrong = Color(0xFF242428);
  static const divider = Color(0xFF27272A);
  static const textPrimary = Color(0xFFF4F4F5);
  static const textBody = Color(0xFFD4D4D8);
  static const textMuted = Color(0xFFA1A1AA);
  static const textDisabled = Color(0xFF52525B);
  static const accent = Color(0xFF7FFFD4);
  static const onAccent = Color(0xFF0E0E10);
  static const success = Color(0xFF22C55E);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF60A5FA);
}

class AppSpacing {
  AppSpacing._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const base = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

class AppRadii {
  AppRadii._();
  static const sm = Radius.circular(8);
  static const md = Radius.circular(12);
  static const lg = Radius.circular(14);
  static const sheet = Radius.circular(20);
  static const pill = Radius.circular(28);
}

ThemeData buildDarkTheme() {
  const font = 'Pretendard';

  final textTheme = const TextTheme(
    displaySmall: TextStyle(fontFamily: font, fontSize: 28, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.25),
    titleLarge: TextStyle(fontFamily: font, fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.3),
    titleMedium: TextStyle(fontFamily: font, fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textBody, height: 1.5),
    bodyLarge: TextStyle(fontFamily: font, fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.textBody, height: 1.55),
    bodyMedium: TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.textBody, height: 1.5),
    bodySmall: TextStyle(fontFamily: font, fontSize: 13, fontWeight: FontWeight.w400, color: AppColors.textMuted, height: 1.4),
    labelLarge: TextStyle(fontFamily: font, fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.0),
    labelMedium: TextStyle(fontFamily: font, fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.accent, height: 1.0),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: font,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      error: AppColors.error,
      onError: AppColors.textPrimary,
    ),
    dividerColor: AppColors.divider,
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: false,
    ),
  );
}
```

- [ ] **Step 2: analyze 통과**

```bash
flutter analyze lib/core/theme.dart
```

- [ ] **Step 3: 커밋**

```bash
git add lib/core/theme.dart
git commit -m "feat(core): add dark theme tokens (colors, typography, spacing)"
```

---

### Task 13: Hive 모델 — Turn

**Files:**
- Create: `lib/data/models/turn.dart`
- Create: `lib/data/hive_boxes.dart`

- [ ] **Step 1: 박스 상수 작성**

```dart
// lib/data/hive_boxes.dart
//
// Hive 박스 이름과 스키마 버전의 단일 진실 원천.

class HiveBoxes {
  HiveBoxes._();
  static const retrospects = 'retrospects_v1';
  static const appMeta = 'app_meta';
  static const currentSchemaVersion = 1;
}

class HiveTypeIds {
  HiveTypeIds._();
  static const retrospect = 0;
  static const turn = 1;
}
```

- [ ] **Step 2: Turn 모델 작성 (codegen용 어노테이션)**

```dart
// lib/data/models/turn.dart
//
// 대화의 한 턴. speaker는 'user' | 'ai'.

import 'package:hive/hive.dart';

import '../hive_boxes.dart';

part 'turn.g.dart';

@HiveType(typeId: HiveTypeIds.turn)
class Turn {
  Turn({required this.speaker, required this.text, required this.at});

  @HiveField(0)
  final String speaker;

  @HiveField(1)
  final String text;

  @HiveField(2)
  final DateTime at;
}
```

- [ ] **Step 3: codegen 실행**

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Expected: `turn.g.dart` 생성. 실패 시 `hive_generator`와 `build_runner` 버전 확인.

- [ ] **Step 4: analyze 통과**

```bash
flutter analyze lib/data/
```

- [ ] **Step 5: 커밋**

```bash
git add lib/data/models/turn.dart lib/data/models/turn.g.dart lib/data/hive_boxes.dart
git commit -m "feat(data): add Turn hive model + box constants"
```

---

### Task 14: Hive 모델 — Retrospect

**Files:**
- Create: `lib/data/models/retrospect.dart`

- [ ] **Step 1: 모델 작성**

```dart
// lib/data/models/retrospect.dart
//
// 회고 1건. 통화 종료 후 요약·키워드·기분이 비어있을 수도 있다(LLM 실패 시).

import 'package:hive/hive.dart';

import '../hive_boxes.dart';
import 'turn.dart';

part 'retrospect.g.dart';

@HiveType(typeId: HiveTypeIds.retrospect)
class Retrospect {
  Retrospect({
    required this.id,
    required this.createdAt,
    required this.durationSec,
    required this.turns,
    required this.summary,
    required this.keywords,
    required this.mood,
    this.schemaVersion = HiveBoxes.currentSchemaVersion,
  });

  @HiveField(0)
  final String id;

  @HiveField(1)
  final DateTime createdAt;

  @HiveField(2)
  final int durationSec;

  @HiveField(3)
  final List<Turn> turns;

  @HiveField(4)
  final String summary;

  @HiveField(5)
  final List<String> keywords;

  @HiveField(6)
  final String mood;

  @HiveField(7)
  final int schemaVersion;
}
```

- [ ] **Step 2: codegen**

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

- [ ] **Step 3: analyze 통과**

```bash
flutter analyze lib/data/
```

- [ ] **Step 4: 커밋**

```bash
git add lib/data/models/retrospect.dart lib/data/models/retrospect.g.dart
git commit -m "feat(data): add Retrospect hive model"
```

---

### Task 15: RetrospectRepository CRUD (TDD)

**Files:**
- Create: `lib/data/repositories/retrospect_repository.dart`
- Test: `test/data/retrospect_repository_test.dart`

- [ ] **Step 1: 테스트 먼저**

```dart
// test/data/retrospect_repository_test.dart
import 'dart:io';

import 'package:ask_me_today/data/hive_boxes.dart';
import 'package:ask_me_today/data/models/retrospect.dart';
import 'package:ask_me_today/data/models/turn.dart';
import 'package:ask_me_today/data/repositories/retrospect_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tmp;
  late RetrospectRepository repo;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('amt_repo_');
    Hive
      ..init(tmp.path)
      ..registerAdapter(RetrospectAdapter())
      ..registerAdapter(TurnAdapter());
    repo = RetrospectRepository();
    await repo.init();
  });

  tearDown(() async {
    await Hive.close();
    await tmp.delete(recursive: true);
  });

  Retrospect _mk(String id, DateTime at) => Retrospect(
        id: id,
        createdAt: at,
        durationSec: 90,
        turns: [
          Turn(speaker: 'ai', text: '오늘 어땠어?', at: at),
          Turn(speaker: 'user', text: '그냥 평범했어', at: at.add(const Duration(seconds: 5))),
        ],
        summary: '평범한 하루',
        keywords: const ['하루', '평범', '기록'],
        mood: '😌',
      );

  test('save & getById', () async {
    final r = _mk('a', DateTime(2026, 4, 20, 21, 45));
    await repo.save(r);
    final loaded = await repo.getById('a');
    expect(loaded, isNotNull);
    expect(loaded!.summary, '평범한 하루');
    expect(loaded.turns.length, 2);
  });

  test('getAll은 createdAt desc 정렬', () async {
    final older = _mk('o', DateTime(2026, 4, 19));
    final newer = _mk('n', DateTime(2026, 4, 20));
    await repo.save(older);
    await repo.save(newer);
    final all = await repo.getAll();
    expect(all.map((e) => e.id).toList(), ['n', 'o']);
  });

  test('delete', () async {
    final r = _mk('x', DateTime.now());
    await repo.save(r);
    await repo.delete('x');
    expect(await repo.getById('x'), isNull);
  });

  test('watchAll은 save 시 새 스냅샷 내보낸다', () async {
    final stream = repo.watchAll();
    final events = <List<Retrospect>>[];
    final sub = stream.listen(events.add);

    await repo.save(_mk('a', DateTime(2026, 4, 20)));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await repo.save(_mk('b', DateTime(2026, 4, 20, 0, 0, 1)));
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(events.length, greaterThanOrEqualTo(2));
    expect(events.last.map((e) => e.id).toSet(), {'a', 'b'});
    await sub.cancel();
  });
}
```

- [ ] **Step 2: 테스트 실패 확인**

```bash
flutter test test/data/retrospect_repository_test.dart
```

Expected: Import not found.

- [ ] **Step 3: 구현**

```dart
// lib/data/repositories/retrospect_repository.dart
//
// Hive의 단일 접근점. 위젯·컨트롤러는 Hive.openBox를 직접 호출하지 않는다.

import 'dart:async';

import 'package:hive/hive.dart';

import '../../core/result.dart';
import '../../core/errors/app_error.dart';
import '../hive_boxes.dart';
import '../models/retrospect.dart';

class RetrospectRepository {
  RetrospectRepository();

  Box<Retrospect>? _box;

  Future<void> init() async {
    _box = await Hive.openBox<Retrospect>(HiveBoxes.retrospects);
  }

  Box<Retrospect> get _requireBox {
    final b = _box;
    if (b == null) {
      throw StateError('RetrospectRepository not initialized');
    }
    return b;
  }

  Future<List<Retrospect>> getAll() async {
    final list = _requireBox.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<Retrospect?> getById(String id) async {
    return _requireBox.get(id);
  }

  Future<Result<void, RepoError>> save(Retrospect r) async {
    try {
      await _requireBox.put(r.id, r);
      return const Ok(null);
    } catch (e) {
      return Err(RepoWriteFailed(e.toString()));
    }
  }

  Future<Result<void, RepoError>> delete(String id) async {
    try {
      await _requireBox.delete(id);
      return const Ok(null);
    } catch (e) {
      return Err(RepoWriteFailed(e.toString()));
    }
  }

  Future<void> clearAll() async => _requireBox.clear();

  Stream<List<Retrospect>> watchAll() async* {
    yield await getAll();
    await for (final _ in _requireBox.watch()) {
      yield await getAll();
    }
  }
}
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
flutter test test/data/retrospect_repository_test.dart
```

Expected: `+4: All tests passed!`

- [ ] **Step 5: 커밋**

```bash
git add lib/data/repositories/retrospect_repository.dart test/data/retrospect_repository_test.dart
git commit -m "feat(data): add RetrospectRepository with save/getAll/watch/delete + tests"
```

---

### Task 16: Repository 마이그레이션 (TDD)

**Files:**
- Modify: `lib/data/repositories/retrospect_repository.dart`
- Modify: `test/data/retrospect_repository_test.dart`

- [ ] **Step 1: 마이그레이션 테스트 추가**

`test/data/retrospect_repository_test.dart`의 `main()` 안에 아래 그룹을 추가.

```dart
group('migration', () {
  test('app_meta에 schemaVersion 없으면 현재 버전으로 기록', () async {
    final meta = await Hive.openBox('app_meta');
    expect(meta.get('schemaVersion'), isNull);

    await repo.migrateIfNeeded();

    expect(meta.get('schemaVersion'), HiveBoxes.currentSchemaVersion);
  });

  test('이미 현재 버전이면 no-op', () async {
    final meta = await Hive.openBox('app_meta');
    await meta.put('schemaVersion', HiveBoxes.currentSchemaVersion);

    final report = await repo.migrateIfNeeded();
    expect(report.migrated, false);
  });
});
```

기존 `import 'package:ask_me_today/data/repositories/retrospect_repository.dart';`가 이미 있으므로 추가 import는 필요 없다 (`MigrationReport`가 같은 파일에서 export됨).

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/data/retrospect_repository_test.dart
```

Expected: `MigrationReport` 미정의.

- [ ] **Step 3: 구현 추가**

`retrospect_repository.dart`에 아래를 추가.

```dart
class MigrationReport {
  const MigrationReport({required this.migrated, this.backupBoxName});
  final bool migrated;
  final String? backupBoxName;
}

extension RetrospectRepositoryMigration on RetrospectRepository {
  Future<MigrationReport> migrateIfNeeded() async {
    final meta = await Hive.openBox(HiveBoxes.appMeta);
    final current = meta.get('schemaVersion') as int?;
    if (current == HiveBoxes.currentSchemaVersion) {
      return const MigrationReport(migrated: false);
    }
    // MVP는 버전 1만 존재. 향후 변경 시 여기서 분기.
    await meta.put('schemaVersion', HiveBoxes.currentSchemaVersion);
    return const MigrationReport(migrated: true);
  }
}
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
flutter test test/data/retrospect_repository_test.dart
```

Expected: 전 테스트 통과.

- [ ] **Step 5: 커밋**

```bash
git add lib/data/repositories/retrospect_repository.dart test/data/retrospect_repository_test.dart
git commit -m "feat(data): migrateIfNeeded stamps schema version on app_meta"
```

---

### Task 17: LLM Message 모델 + 파서 (TDD)

**Files:**
- Create: `lib/data/models/message.dart`
- Create: `lib/services/llm_service.dart` (파서 섹션만 우선)
- Test: `test/services/llm_service_test.dart`

- [ ] **Step 1: Message 모델 작성**

```dart
// lib/data/models/message.dart
//
// LLM 히스토리의 한 메시지. Hive에는 저장하지 않고 런타임에서만 쓴다.

class Message {
  const Message({required this.role, required this.content});
  final String role; // 'system' | 'user' | 'assistant'
  final String content;

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}
```

- [ ] **Step 2: 파서 테스트 먼저**

```dart
// test/services/llm_service_test.dart
import 'package:ask_me_today/core/result.dart';
import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/services/llm_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseSummary', () {
    test('유효 JSON 파싱', () {
      const raw = '''
{
  "summary": "회의 피로가 있었지만 팀과 정리했다.",
  "keywords": ["회의", "피로", "팀"],
  "mood": "😌"
}''';
      final res = LlmService.parseSummary(raw);
      expect(res.isOk, true);
      final sum = (res as Ok<Summary, LlmError>).value;
      expect(sum.keywords, ['회의', '피로', '팀']);
      expect(sum.mood, '😌');
    });

    test('코드블록 감싸진 JSON도 파싱', () {
      const raw = '```json\n{"summary":"s","keywords":["a","b","c"],"mood":"🙂"}\n```';
      expect(LlmService.parseSummary(raw).isOk, true);
    });

    test('keywords가 3개 미만이면 LlmBadResponse', () {
      const raw = '{"summary":"s","keywords":["a","b"],"mood":"🙂"}';
      final res = LlmService.parseSummary(raw);
      expect(res.isErr, true);
      expect((res as Err<Summary, LlmError>).error, isA<LlmBadResponse>());
    });

    test('완전 쓰레기 문자열도 LlmBadResponse', () {
      final res = LlmService.parseSummary('not json at all');
      expect(res.isErr, true);
    });
  });
}
```

- [ ] **Step 3: 실패 확인**

```bash
flutter test test/services/llm_service_test.dart
```

Expected: LlmService/Summary 미정의.

- [ ] **Step 4: 파서 최소 구현**

```dart
// lib/services/llm_service.dart
//
// OpenAI Chat Completions 호출 + 응답 파싱. 서비스 경계에서만 사용.
// LLM 호출을 이 파일 밖에서 하면 CRITICAL 규칙 위반(ARCHITECTURE §4).

import 'dart:convert';

import '../core/errors/app_error.dart';
import '../core/result.dart';
import '../data/models/message.dart';

class Summary {
  const Summary({required this.summary, required this.keywords, required this.mood});
  final String summary;
  final List<String> keywords;
  final String mood;
}

class LlmService {
  LlmService(); // Task 18에서 HTTP client 주입

  static Result<Summary, LlmError> parseSummary(String raw) {
    final cleaned = _stripCodeFence(raw).trim();
    try {
      final obj = jsonDecode(cleaned);
      if (obj is! Map<String, dynamic>) return Err(LlmBadResponse(raw));
      final summary = obj['summary'];
      final keywords = obj['keywords'];
      final mood = obj['mood'];
      if (summary is! String || summary.isEmpty) return Err(LlmBadResponse(raw));
      if (keywords is! List || keywords.length < 3) return Err(LlmBadResponse(raw));
      if (mood is! String || mood.isEmpty) return Err(LlmBadResponse(raw));
      return Ok(Summary(
        summary: summary,
        keywords: keywords.cast<String>().take(3).toList(),
        mood: mood,
      ));
    } catch (_) {
      return Err(LlmBadResponse(raw));
    }
  }

  static String _stripCodeFence(String s) {
    final fence = RegExp(r'^```(?:json)?\s*|\s*```$', multiLine: true);
    return s.replaceAll(fence, '');
  }

  // reply / summarize는 Task 18에서 추가.
}
```

- [ ] **Step 5: 통과 확인**

```bash
flutter test test/services/llm_service_test.dart
```

Expected: `+4: All tests passed!`

- [ ] **Step 6: 커밋**

```bash
git add lib/data/models/message.dart lib/services/llm_service.dart test/services/llm_service_test.dart
git commit -m "feat(llm): add parseSummary with JSON schema validation"
```

---

### Task 18: LlmService HTTP + 에러 매핑 (TDD, mocktail)

**Files:**
- Modify: `lib/services/llm_service.dart`
- Modify: `test/services/llm_service_test.dart`

- [ ] **Step 1: HTTP 테스트 추가**

`test/services/llm_service_test.dart` 하단에 아래 그룹 추가. mocktail로 `http.Client`를 모킹.

```dart
// 상단에 추가
import 'dart:async';
import 'package:ask_me_today/data/models/message.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class _MockClient extends Mock implements http.Client {}

void _registerFallback() {
  registerFallbackValue(Uri.parse('https://x'));
}
```

그리고 `main()` 안:

```dart
group('LlmService.reply HTTP', () {
  setUpAll(_registerFallback);

  test('200 OK → Ok(String)', () async {
    final client = _MockClient();
    when(() => client.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        )).thenAnswer((_) async => http.Response(
          '{"choices":[{"message":{"content":"오늘 하루 어땠어?"}}]}',
          200,
          headers: {'content-type': 'application/json'},
        ));

    final svc = LlmService(
      client: client,
      apiKey: 'sk-test',
      model: 'gpt-4o-mini',
    );
    final res = await svc.reply(
      history: const [Message(role: 'system', content: 'sys')],
      elapsed: const Duration(seconds: 10),
      closing: false,
    );
    expect(res.isOk, true);
    expect((res as Ok<String, LlmError>).value, '오늘 하루 어땠어?');
  });

  test('401 → LlmUnauthorized', () async {
    final client = _MockClient();
    when(() => client.post(any(), headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) async => http.Response('{"error":"bad key"}', 401));
    final svc = LlmService(client: client, apiKey: 'bad', model: 'gpt-4o-mini');
    final res = await svc.reply(history: const [], elapsed: Duration.zero, closing: false);
    expect(res.isErr, true);
    expect((res as Err<String, LlmError>).error, isA<LlmUnauthorized>());
  });

  test('429 Retry-After 반영', () async {
    final client = _MockClient();
    when(() => client.post(any(), headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) async => http.Response('{}', 429, headers: {'retry-after': '3'}));
    final svc = LlmService(client: client, apiKey: 'k', model: 'gpt-4o-mini');
    final res = await svc.reply(history: const [], elapsed: Duration.zero, closing: false);
    expect(res.isErr, true);
    final err = (res as Err<String, LlmError>).error as LlmRateLimited;
    expect(err.retryAfter, const Duration(seconds: 3));
  });

  test('500 → LlmServerError', () async {
    final client = _MockClient();
    when(() => client.post(any(), headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) async => http.Response('boom', 503));
    final svc = LlmService(client: client, apiKey: 'k', model: 'gpt-4o-mini');
    final res = await svc.reply(history: const [], elapsed: Duration.zero, closing: false);
    expect((res as Err<String, LlmError>).error, isA<LlmServerError>());
  });

  test('Timeout → LlmTimeout', () async {
    final client = _MockClient();
    when(() => client.post(any(), headers: any(named: 'headers'), body: any(named: 'body')))
        .thenAnswer((_) => Future.delayed(const Duration(seconds: 30), () => http.Response('', 200)));
    final svc = LlmService(
      client: client,
      apiKey: 'k',
      model: 'gpt-4o-mini',
      timeout: const Duration(milliseconds: 50),
    );
    final res = await svc.reply(history: const [], elapsed: Duration.zero, closing: false);
    expect((res as Err<String, LlmError>).error, isA<LlmTimeout>());
  });
});
```

- [ ] **Step 2: 실패 확인**

```bash
flutter test test/services/llm_service_test.dart
```

Expected: 컴파일 에러(`reply`, 생성자 파라미터 미지원).

- [ ] **Step 3: 구현 확장**

`lib/services/llm_service.dart`를 아래로 **교체**.

```dart
// lib/services/llm_service.dart
//
// OpenAI Chat Completions 호출 + 응답 파싱. 이 파일만 LLM을 부를 수 있다.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/errors/app_error.dart';
import '../core/result.dart';
import '../data/models/message.dart';

class Summary {
  const Summary({required this.summary, required this.keywords, required this.mood});
  final String summary;
  final List<String> keywords;
  final String mood;
}

class LlmService {
  LlmService({
    required http.Client client,
    required String apiKey,
    required String model,
    Duration timeout = const Duration(seconds: 10),
    Uri? endpoint,
  })  : _client = client,
        _apiKey = apiKey,
        _model = model,
        _timeout = timeout,
        _endpoint = endpoint ?? Uri.parse('https://api.openai.com/v1/chat/completions');

  final http.Client _client;
  final String _apiKey;
  final String _model;
  final Duration _timeout;
  final Uri _endpoint;

  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  }) async {
    final body = jsonEncode({
      'model': _model,
      'temperature': 0.8,
      'max_tokens': 120,
      'messages': history.map((m) => m.toJson()).toList(),
    });
    return _call(body, (obj) {
      final content = (obj['choices'] as List).first['message']['content'] as String;
      return content.trim();
    });
  }

  Future<Result<Summary, LlmError>> summarize(List<Message> history) async {
    final body = jsonEncode({
      'model': _model,
      'temperature': 0.3,
      'max_tokens': 400,
      'response_format': {'type': 'json_object'},
      'messages': history.map((m) => m.toJson()).toList(),
    });
    final raw = await _call<String>(body, (obj) {
      return (obj['choices'] as List).first['message']['content'] as String;
    });
    return raw.when(
      ok: (str) => parseSummary(str),
      err: (e) => Err<Summary, LlmError>(e),
    );
  }

  Future<Result<T, LlmError>> _call<T>(
    String body,
    T Function(Map<String, dynamic> obj) mapOk,
  ) async {
    try {
      final res = await _client
          .post(
            _endpoint,
            headers: {
              'content-type': 'application/json',
              'authorization': 'Bearer $_apiKey',
            },
            body: body,
          )
          .timeout(_timeout);

      switch (res.statusCode) {
        case 200:
          final obj = jsonDecode(res.body) as Map<String, dynamic>;
          return Ok(mapOk(obj));
        case 401:
          return const Err(LlmUnauthorized());
        case 429:
          final hdr = res.headers['retry-after'];
          final secs = int.tryParse(hdr ?? '');
          return Err(LlmRateLimited(secs == null ? null : Duration(seconds: secs)));
        default:
          if (res.statusCode >= 500) return Err(LlmServerError(res.statusCode));
          return Err(LlmUnknown('status ${res.statusCode}'));
      }
    } on TimeoutException {
      return const Err(LlmTimeout());
    } on FormatException catch (e) {
      return Err(LlmBadResponse(e.message));
    } catch (e) {
      return const Err(LlmNetwork());
    }
  }

  // 요약 JSON 파서 — reply에서도 재사용할 수 있게 static 유지.
  static Result<Summary, LlmError> parseSummary(String raw) {
    final cleaned = _stripCodeFence(raw).trim();
    try {
      final obj = jsonDecode(cleaned);
      if (obj is! Map<String, dynamic>) return Err(LlmBadResponse(raw));
      final summary = obj['summary'];
      final keywords = obj['keywords'];
      final mood = obj['mood'];
      if (summary is! String || summary.isEmpty) return Err(LlmBadResponse(raw));
      if (keywords is! List || keywords.length < 3) return Err(LlmBadResponse(raw));
      if (mood is! String || mood.isEmpty) return Err(LlmBadResponse(raw));
      return Ok(Summary(
        summary: summary,
        keywords: keywords.cast<String>().take(3).toList(),
        mood: mood,
      ));
    } catch (_) {
      return Err(LlmBadResponse(raw));
    }
  }

  static String _stripCodeFence(String s) {
    final fence = RegExp(r'^```(?:json)?\s*|\s*```$', multiLine: true);
    return s.replaceAll(fence, '');
  }
}
```

- [ ] **Step 4: 테스트 통과 확인**

```bash
flutter test test/services/llm_service_test.dart
```

Expected: 파서 4건 + HTTP 5건 전부 PASS.

- [ ] **Step 5: 커밋**

```bash
git add lib/services/llm_service.dart test/services/llm_service_test.dart
git commit -m "feat(llm): add reply + summarize with 401/429/5xx/timeout mapping"
```

---

### Task 19: DI — Riverpod Provider 번들

**Files:**
- Create: `lib/core/di.dart`

- [ ] **Step 1: Provider 번들 작성**

```dart
// lib/core/di.dart
//
// Phase 0+1 시점에 필요한 Provider만 모은다. 상태 머신·서비스 래퍼는 별도 plan에서 추가.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../data/models/retrospect.dart';
import '../data/repositories/retrospect_repository.dart';
import '../services/llm_service.dart';
import 'env.dart';
import 'logger.dart';

final loggerProvider = Provider<AppLogger>((ref) {
  return AppLogger(level: Env.isDev ? LogLevel.debug : LogLevel.warning);
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final llmServiceProvider = Provider<LlmService>((ref) {
  return LlmService(
    client: ref.watch(httpClientProvider),
    apiKey: Env.openAiKey,
    model: Env.openAiModel,
  );
});

final retrospectRepositoryProvider = Provider<RetrospectRepository>((ref) {
  throw UnimplementedError('override with initialized repo in main()');
});

final retrospectsProvider = StreamProvider<List<Retrospect>>((ref) {
  return ref.watch(retrospectRepositoryProvider).watchAll();
});
```

- [ ] **Step 2: analyze 통과**

```bash
flutter analyze lib/core/di.dart
```

- [ ] **Step 3: 커밋**

```bash
git add lib/core/di.dart
git commit -m "feat(core): add riverpod providers for logger/http/llm/repo"
```

---

### Task 20: l10n 스텁 (strings_ko.arb)

**Files:**
- Create: `lib/core/l10n/strings_ko.arb`
- Create: `l10n.yaml`
- Modify: `pubspec.yaml` (flutter_localizations 의존성 + generate: true)

- [ ] **Step 1: `pubspec.yaml`에 l10n 추가**

`dependencies` 아래에 추가.

```yaml
dependencies:
  # ... 기존
  flutter_localizations:
    sdk: flutter

flutter:
  generate: true
  uses-material-design: true
  # ... 기존 assets/fonts
```

- [ ] **Step 2: `l10n.yaml` 생성**

```yaml
arb-dir: lib/core/l10n
template-arb-file: strings_ko.arb
output-localization-file: app_localizations.dart
output-class: AppLocalizations
output-dir: lib/core/l10n/generated
synthetic-package: false
nullable-getter: false
```

- [ ] **Step 3: 스텁 ARB 작성**

```json
{
  "@@locale": "ko",
  "appTitle": "하루 회고",
  "@appTitle": { "description": "앱 표시명" },
  "homeEmptyTitle": "아직 기록이 없어",
  "homeEmptyCta": "오늘 통화하기",
  "permissionMicTitle": "마이크가 필요해",
  "permissionMicBody": "음성 회고를 위해 마이크 접근이 필요해. 기기 안에만 저장돼.",
  "permissionOpenSettings": "설정 열기"
}
```

- [ ] **Step 4: codegen**

```bash
flutter pub get
flutter gen-l10n
```

Expected: `lib/core/l10n/generated/app_localizations.dart` 생성.

- [ ] **Step 5: 커밋**

```bash
git add pubspec.yaml pubspec.lock l10n.yaml lib/core/l10n/
git commit -m "feat(core): scaffold l10n (ko) with stub strings"
```

---

### Task 21: main.dart 부트스트랩 + app.dart

**Files:**
- Modify: `lib/main.dart`
- Create: `lib/app.dart`

- [ ] **Step 1: `lib/app.dart` 생성**

```dart
// lib/app.dart
//
// MaterialApp + 테마 + 플레이스홀더 홈 화면. 실제 라우팅은 Phase 3에서.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/l10n/generated/app_localizations.dart';
import 'core/theme.dart';

class AskMeTodayApp extends StatelessWidget {
  const AskMeTodayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ask_me_today',
      theme: buildDarkTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('ko'),
      home: const _BootHome(),
    );
  }
}

class _BootHome extends StatelessWidget {
  const _BootHome();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Text(
            l.appTitle,
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: `lib/main.dart` 교체**

```dart
// lib/main.dart
//
// 앱 진입. Hive 오픈, dotenv 로드, repo 초기화 후 ProviderScope 장착.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/di.dart';
import 'core/env.dart';
import 'data/hive_boxes.dart';
import 'data/models/retrospect.dart';
import 'data/models/turn.dart';
import 'data/repositories/retrospect_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);

  await Env.load();

  await Hive.initFlutter();
  Hive
    ..registerAdapter(RetrospectAdapter())
    ..registerAdapter(TurnAdapter());

  final repo = RetrospectRepository();
  await repo.init();
  await repo.migrateIfNeeded();

  runApp(
    ProviderScope(
      overrides: [
        retrospectRepositoryProvider.overrideWithValue(repo),
      ],
      child: const AskMeTodayApp(),
    ),
  );
}
```

- [ ] **Step 3: 실행**

```bash
flutter run -d <device_or_simulator>
```

Expected: 다크 배경에 "하루 회고" 텍스트가 Pretendard로 표시. 콘솔에 에러 없음.

- [ ] **Step 4: 커밋**

```bash
git add lib/main.dart lib/app.dart
git commit -m "feat: bootstrap app with hive init + riverpod scope + localized home"
```

---

### Task 22: Smoke 테스트

**Files:**
- Create: `test/smoke_test.dart`

- [ ] **Step 1: 위젯 테스트 작성**

```dart
// test/smoke_test.dart
import 'package:ask_me_today/app.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('boots and shows localized title', (tester) async {
    await tester.pumpWidget(const AskMeTodayApp());
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(Scaffold));
    final l = AppLocalizations.of(ctx);
    expect(find.text(l.appTitle), findsOneWidget);
  });
}
```

- [ ] **Step 2: 실행**

```bash
flutter test test/smoke_test.dart
```

Expected: `+1: All tests passed!`

- [ ] **Step 3: 전체 테스트·analyze 통과 최종 확인**

```bash
flutter analyze
flutter test
```

Expected: `No issues found!`, 모든 단위·위젯 테스트 통과.

- [ ] **Step 4: 커밋**

```bash
git add test/smoke_test.dart
git commit -m "test: smoke test verifies app boots and renders title"
```

---

## Verification (Phase 0+1 DoD)

Plan 종료 시 아래가 전부 참이어야 한다.

- [ ] `flutter analyze` → `No issues found!`
- [ ] `flutter test` → 모든 테스트 통과 (Result 4건, Logger 5건, Repository 6건+, LLM 9건, Smoke 1건)
- [ ] `flutter run`으로 iOS/Android 시뮬레이터 또는 실기기에서 부팅 후 "하루 회고" 타이틀이 Pretendard 다크 배경으로 보임
- [ ] `git status`에 `.env`가 **추적되지 않음** (`?? .env`로 나오거나 커밋 안 됨)
- [ ] `git log --oneline`에 conventional commit 메시지 9~12개 기록 (Phase 0: 7개, Phase 1: 10~12개)
- [ ] 코드 리뷰 체크:
  - `lib/services/llm_service.dart` **밖에서 `http.post`를 OpenAI로 호출하는 코드 없음**
  - `Hive.openBox`가 `lib/data/repositories/retrospect_repository.dart` **밖에서 호출되는 곳은 `main.dart`의 `app_meta`(마이그레이션) 한 곳뿐**
  - `lib/features/` **아래 시간 관련 하드코딩된 `Duration` 없음** (이 Phase에서는 `features/` 디렉토리 자체를 만들지 않음 — Phase 2에서 `timings.dart`와 함께 등장)
  - `.env`·`OPENAI_API_KEY`가 커밋 diff에 없음

---

## Cross-Phase 체크리스트 (CRITICAL 규칙 — Phase 2~5에서도 유지)

- [ ] LLM 호출은 `lib/services/llm_service.dart`에서만
- [ ] Hive 접근은 `RetrospectRepository`에서만
- [ ] `CallController`만 통화 상태를 변경 (Phase 2에서 생김)
- [ ] `.env`·키·서명 파일 커밋 금지
- [ ] 로그에 발화 원문·LLM 응답 원문 금지 → `.maskedPreview()` 필수
- [ ] TTS 재생 중 STT 금지 (Phase 2 구현 시 `ttsComplete`로만 `Listening` 전이)
- [ ] 서비스 공개 메서드는 `Result<T, E>` 반환
- [ ] 시간 상수는 `lib/features/call/timings.dart`에만 (Phase 2)
- [ ] 연속 기록·감점·강박 유도 문구 금지
- [ ] AI 발화: 반말 + 1~2문장 + 공감+꼬리질문만 (Phase 2 prompt에서 검증)
- [ ] 모든 사용자 대면 문자열은 ARB 경유
- [ ] 파일당 public 클래스 1개 원칙 (예외는 밀접하게 결합된 sealed family만)
- [ ] 파일 상단 "이 파일이 하는 일" 한 줄 주석

---

## 다음 Plan 후보 (이 Plan 종료 후 새 파일로 생성)

1. **Phase 2 — Call State Machine Plan**
   - `lib/features/call/timings.dart`, `openers.dart`, `silence_policy.dart`, `crisis_filter.dart`, `prompt.dart`, `error_policy.dart`
   - `CallState` sealed + `CallEvent`
   - `CallController` `StateNotifier` 구현 + 전이 48개 테스트 (`fake_async`)
   - `SttService`, `TtsService`, `AudioSessionService`, `ConnectivityService`, `PermissionService` 래퍼 + 인터페이스 테스트

2. **Phase 3 — UI Screens Plan**
   - `PermissionScreen` → `HomeScreen` → `CallScreen` → `SummaryScreen` → `DetailScreen`
   - `WaveOrb`, `StatusLabel`, `CallTimer`, `Caption`, `SummaryCard`, `RetrospectTile` 등 위젯
   - 위젯 테스트 (빈/로딩/에러 상태)

3. **Phase 4 — Integration & Polish Plan**
   - 인터럽션·백그라운드 라이프사이클
   - 코치마크·마이크로 리워드·되돌아오기 카피
   - 오프라인 배너·바텀시트(종료확인, 권한, TTS 설치)
   - 접근성 (VoiceOver/TalkBack, 다이나믹 타입)

4. **Phase 5 — QA & Release Plan**
   - 통합 테스트 (실기기 골든 패스)
   - E01~E34 수동 체크리스트
   - 성능 프로파일링(p95 지연, 메모리)
   - 릴리즈 체크리스트(서버 프록시 전환, Hive 암호화, 앱 아이콘·스플래시)
