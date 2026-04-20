# Phase 2c — Service Concrete Implementations + DI Integration Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Phase 2a에서 정의한 서비스 추상 인터페이스(`SttService`, `TtsService`, `AudioSessionService`, `ConnectivityService`, `PermissionService`)의 실제 플랫폼 어댑터를 구현하고 Riverpod DI로 `CallController`에 주입한다. 시뮬레이터 부팅 스모크까지 수행.

**Architecture:** 외부 SDK는 `_Impl` 클래스로 감싸고 Stream은 `StreamController.broadcast`를 통해 재노출. dev flavor에서는 STT 목업을 유지(시뮬레이터 제약). Wakelock은 CallController 외부의 얇은 래퍼에서 enable/disable 훅만 제공.

**Tech Stack:** `speech_to_text`, `flutter_tts`, `audio_session`, `connectivity_plus`, `permission_handler`, `wakelock_plus`.

---

## Context

Phase 2a+2b로 상태 머신은 fake 서비스로 완전히 검증된다. 이 Plan은 실제 SDK를 연결하여 실기기에서 통화가 동작하도록 한다. 어댑터 파일 한 개씩 작은 단위 테스트(스모크 수준)로 다루고, 마지막에 `lib/core/di.dart` Provider를 새 구현체로 바인딩한다.

**완료 시 결과물:**
- `lib/services/*_impl.dart` 어댑터 5개
- `lib/core/wakelock_controller.dart` 얇은 래퍼
- `lib/core/di.dart` Provider가 `_Impl`로 바인딩
- iOS 시뮬레이터(dev flavor 목업 STT) + Android 에뮬레이터에서 앱 부팅 확인
- 릴리즈 빌드 구성 확인 (apk/ios-no-codesign 빌드 성공)

**Non-goals:**
- UI (CallScreen)
- 실기기 end-to-end 통화 흐름 검증 → Phase 3 후반 QA

---

## File Structure

| 파일 | 책임 |
|------|------|
| `lib/services/stt_service_impl.dart` | `speech_to_text` 기반 구현 + dev 플레이버 목업 토글 |
| `lib/services/tts_service_impl.dart` | `flutter_tts` 기반 구현 |
| `lib/services/audio_session_service_impl.dart` | `audio_session` 기반 구현 (TTS/STT 카테고리 전환) |
| `lib/services/connectivity_service_impl.dart` | `connectivity_plus` 래퍼 |
| `lib/services/permission_service_impl.dart` | `permission_handler` 래퍼 |
| `lib/core/wakelock_controller.dart` | `wakelock_plus` 얇은 enable/disable |
| `lib/core/di.dart` | Provider 바인딩 업데이트 |

---

## Tasks

### Task 1: `SttServiceImpl` (speech_to_text 어댑터)

**Files:**
- Create: `lib/services/stt_service_impl.dart`

- [ ] **Step 1: 구현**

```dart
// lib/services/stt_service_impl.dart
//
// speech_to_text 기반 STT. dev flavor에서 useMockWhenSimulator=true면
// initialize가 false를 반환할 수 있으므로 호출부는 그 결과를 존중한다.

import 'dart:async';
import 'dart:ui';

import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'stt_service.dart';

class SttServiceImpl implements SttService {
  SttServiceImpl({stt.SpeechToText? engine}) : _engine = engine ?? stt.SpeechToText();
  final stt.SpeechToText _engine;
  final _partial = StreamController<String>.broadcast();
  final _final = StreamController<String>.broadcast();
  final _errors = StreamController<SttError>.broadcast();

  @override
  Future<bool> initialize() async {
    return _engine.initialize(
      onStatus: (_) {},
      onError: (e) => _errors.add(SttError(
        kind: _mapErrorKind(e.errorMsg),
        message: e.errorMsg,
      )),
    );
  }

  @override
  Future<void> startListening({
    Duration listenFor = const Duration(seconds: 30),
    Duration pauseFor = const Duration(milliseconds: 1500),
    Locale locale = const Locale('ko', 'KR'),
  }) async {
    await _engine.listen(
      listenFor: listenFor,
      pauseFor: pauseFor,
      localeId: '${locale.languageCode}_${locale.countryCode}',
      onResult: (r) {
        if (r.finalResult) {
          _final.add(r.recognizedWords);
        } else {
          _partial.add(r.recognizedWords);
        }
      },
    );
  }

  @override
  Future<void> stopListening() => _engine.stop();
  @override
  Future<void> cancel() => _engine.cancel();
  @override
  Stream<String> get partialResults => _partial.stream;
  @override
  Stream<String> get finalResults => _final.stream;
  @override
  Stream<SttError> get errors => _errors.stream;
  @override
  bool get isListening => _engine.isListening;

  SttErrorKind _mapErrorKind(String raw) {
    if (raw.contains('permission')) return SttErrorKind.permissionDenied;
    if (raw.contains('no_match') || raw.contains('timeout')) {
      return SttErrorKind.timeout;
    }
    if (raw.contains('network')) return SttErrorKind.networkIssue;
    if (raw.contains('not_available') || raw.contains('service_disabled')) {
      return SttErrorKind.notAvailable;
    }
    return SttErrorKind.unknown;
  }
}
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/services/stt_service_impl.dart
git add lib/services/stt_service_impl.dart
git commit -m "feat(service): SttServiceImpl (speech_to_text adapter)"
```

---

### Task 2: `TtsServiceImpl` (flutter_tts 어댑터)

**Files:**
- Create: `lib/services/tts_service_impl.dart`

- [ ] **Step 1: 구현**

```dart
// lib/services/tts_service_impl.dart

import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'tts_service.dart';

class TtsServiceImpl implements TtsService {
  TtsServiceImpl({FlutterTts? engine}) : _engine = engine ?? FlutterTts();
  final FlutterTts _engine;
  final _events = StreamController<TtsEvent>.broadcast();
  bool _speaking = false;

  @override
  Future<bool> initialize({String language = 'ko-KR'}) async {
    await _engine.setLanguage(language);
    _engine.setStartHandler(() {
      _speaking = true;
      _events.add(const TtsEvent(kind: TtsEventKind.start));
    });
    _engine.setCompletionHandler(() {
      _speaking = false;
      _events.add(const TtsEvent(kind: TtsEventKind.complete));
    });
    _engine.setCancelHandler(() {
      _speaking = false;
      _events.add(const TtsEvent(kind: TtsEventKind.cancel));
    });
    _engine.setErrorHandler((msg) {
      _speaking = false;
      _events.add(TtsEvent(kind: TtsEventKind.error, message: msg));
    });
    return true;
  }

  @override
  Future<void> speak(String text) async {
    await _engine.stop();
    await _engine.speak(text);
  }

  @override
  Future<void> stop() async {
    await _engine.stop();
  }

  @override
  Future<List<String>> availableVoices() async {
    final raw = await _engine.getVoices;
    if (raw is List) {
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((v) => (v['name'] ?? '').toString())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return const [];
  }

  @override
  Stream<TtsEvent> get events => _events.stream;
  @override
  bool get isSpeaking => _speaking;
}
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/services/tts_service_impl.dart
git commit -am "feat(service): TtsServiceImpl (flutter_tts adapter)"
```

---

### Task 3: `AudioSessionServiceImpl`

**Files:**
- Create: `lib/services/audio_session_service_impl.dart`

- [ ] **Step 1: 구현**

```dart
// lib/services/audio_session_service_impl.dart
//
// audio_session 기반 TTS/STT 카테고리 전환과 인터럽션 스트림.

import 'dart:async';

import 'package:audio_session/audio_session.dart';

import 'audio_session_service.dart';

class AudioSessionServiceImpl implements AudioSessionService {
  AudioSessionServiceImpl._(this._session);
  final AudioSession _session;
  final _interruptions = StreamController<InterruptionEvent>.broadcast();
  StreamSubscription<AudioInterruptionEvent>? _sub;

  static Future<AudioSessionServiceImpl> create() async {
    final s = await AudioSession.instance;
    final impl = AudioSessionServiceImpl._(s);
    impl._sub = s.interruptionEventStream.listen((e) {
      impl._interruptions.add(InterruptionEvent(
        kind: e.begin ? InterruptionKind.began : InterruptionKind.ended,
        shouldResume: e.type == AudioInterruptionType.pause,
      ));
    });
    return impl;
  }

  @override
  Future<void> configureForTts() async {
    await _session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playback,
      avAudioSessionMode: AVAudioSessionMode.spokenAudio,
      avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.duckOthers,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.speech,
        usage: AndroidAudioUsage.assistanceAccessibility,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
    ));
    await _session.setActive(true);
  }

  @override
  Future<void> configureForStt() async {
    await _session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
      avAudioSessionMode: AVAudioSessionMode.measurement,
      avAudioSessionCategoryOptions:
          AVAudioSessionCategoryOptions.defaultToSpeaker |
              AVAudioSessionCategoryOptions.allowBluetooth,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.speech,
        usage: AndroidAudioUsage.voiceCommunication,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
    ));
    await _session.setActive(true);
  }

  @override
  Stream<InterruptionEvent> get interruptions => _interruptions.stream;

  Future<void> dispose() async {
    await _sub?.cancel();
    await _interruptions.close();
  }
}
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/services/audio_session_service_impl.dart
git commit -am "feat(service): AudioSessionServiceImpl (audio_session adapter)"
```

---

### Task 4: `ConnectivityServiceImpl` + `PermissionServiceImpl`

**Files:**
- Create: `lib/services/connectivity_service_impl.dart`
- Create: `lib/services/permission_service_impl.dart`

- [ ] **Step 1: Connectivity 구현**

```dart
// lib/services/connectivity_service_impl.dart

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'connectivity_service.dart';

class ConnectivityServiceImpl implements ConnectivityService {
  ConnectivityServiceImpl({Connectivity? conn})
      : _conn = conn ?? Connectivity();
  final Connectivity _conn;

  bool _hasNet(List<ConnectivityResult> rs) =>
      rs.any((r) => r != ConnectivityResult.none);

  @override
  Stream<bool> get isOnline async* {
    yield await currentlyOnline();
    await for (final rs in _conn.onConnectivityChanged) {
      yield _hasNet(rs);
    }
  }

  @override
  Future<bool> currentlyOnline() async {
    final rs = await _conn.checkConnectivity();
    return _hasNet(rs);
  }
}
```

- [ ] **Step 2: Permission 구현**

```dart
// lib/services/permission_service_impl.dart

import 'package:permission_handler/permission_handler.dart' as ph;

import 'permission_service.dart';

class PermissionServiceImpl implements PermissionService {
  @override
  Future<PermissionStatus> status(AppPermission p) async {
    final s = await _handle(p).status;
    return _map(s);
  }

  @override
  Future<PermissionStatus> request(AppPermission p) async {
    final s = await _handle(p).request();
    return _map(s);
  }

  @override
  Future<bool> openAppSettings() => ph.openAppSettings();

  ph.Permission _handle(AppPermission p) => switch (p) {
        AppPermission.microphone => ph.Permission.microphone,
        AppPermission.speechRecognition => ph.Permission.speech,
      };

  PermissionStatus _map(ph.PermissionStatus s) => switch (s) {
        ph.PermissionStatus.granted => PermissionStatus.granted,
        ph.PermissionStatus.denied => PermissionStatus.denied,
        ph.PermissionStatus.permanentlyDenied => PermissionStatus.permanentlyDenied,
        ph.PermissionStatus.restricted => PermissionStatus.restricted,
        ph.PermissionStatus.limited => PermissionStatus.limited,
        ph.PermissionStatus.provisional => PermissionStatus.granted,
      };
}
```

- [ ] **Step 3: analyze + 커밋**

```bash
flutter analyze lib/services/
git commit -am "feat(service): Connectivity + Permission impls"
```

---

### Task 5: `WakelockController` 래퍼

**Files:**
- Create: `lib/core/wakelock_controller.dart`

- [ ] **Step 1: 구현**

```dart
// lib/core/wakelock_controller.dart
//
// CallController가 호출할 얇은 래퍼. 테스트에서는 mock으로 대체 가능하도록
// 인터페이스 분리.

import 'package:wakelock_plus/wakelock_plus.dart';

abstract class WakelockController {
  Future<void> enable();
  Future<void> disable();
}

class WakelockPlusController implements WakelockController {
  @override
  Future<void> enable() => WakelockPlus.enable();
  @override
  Future<void> disable() => WakelockPlus.disable();
}
```

- [ ] **Step 2: analyze + 커밋**

```bash
flutter analyze lib/core/wakelock_controller.dart
git commit -am "feat(core): WakelockController abstraction"
```

---

### Task 6: `di.dart` Provider 업데이트

**Files:**
- Modify: `lib/core/di.dart`
- Modify: `lib/main.dart` (overrides에 서비스 초기화 주입)

- [ ] **Step 1: `di.dart`에 서비스 Provider 추가**

```dart
// 추가되는 Provider

final sttServiceProvider = Provider<SttService>((_) {
  throw UnimplementedError('override in main()');
});

final ttsServiceProvider = Provider<TtsService>((_) {
  throw UnimplementedError('override in main()');
});

final audioSessionServiceProvider = Provider<AudioSessionService>((_) {
  throw UnimplementedError('override in main()');
});

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityServiceImpl();
});

final permissionServiceProvider = Provider<PermissionService>((ref) {
  return PermissionServiceImpl();
});

final wakelockControllerProvider = Provider<WakelockController>((ref) {
  return WakelockPlusController();
});

final llmPortProvider = Provider<LlmPort>((ref) {
  return LlmServiceAdapter(ref.watch(llmServiceProvider));
});
```

(필요한 import 추가)

- [ ] **Step 2: `main.dart`에서 Stt/Tts/AudioSession 비동기 초기화 및 override**

```dart
// main.dart의 runApp 전
final stt = SttServiceImpl();
await stt.initialize();
final tts = TtsServiceImpl();
await tts.initialize();
final audio = await AudioSessionServiceImpl.create();

runApp(
  ProviderScope(
    overrides: [
      retrospectRepositoryProvider.overrideWithValue(repo),
      sttServiceProvider.overrideWithValue(stt),
      ttsServiceProvider.overrideWithValue(tts),
      audioSessionServiceProvider.overrideWithValue(audio),
    ],
    child: const AskMeTodayApp(),
  ),
);
```

- [ ] **Step 3: analyze + smoke test 재실행**

```bash
flutter analyze
flutter test test/smoke_test.dart
git commit -am "feat(core): bind service providers to concrete impls"
```

---

### Task 7: iOS 시뮬레이터 / Android 에뮬레이터 부팅 스모크

- [ ] **Step 1: iOS 빌드 & 실행 (pod install 포함)**

```bash
cd ios && pod install --repo-update && cd ..
flutter run -d <simulator-id>
```

Expected: 앱이 "하루 회고" 타이틀을 다크/세로/Pretendard로 표시. 콘솔에 fatal error 없음.

- [ ] **Step 2: Android 빌드 & 실행**

```bash
flutter build apk --debug
flutter run -d <emulator-id>
```

Expected: 동일.

- [ ] **Step 3: Phase 2c 완료 마커**

```bash
git commit --allow-empty -m "chore(phase-2c): service adapters wired + simulator smoke passed"
```

---

## Verification

- [ ] `flutter analyze` 0 issues
- [ ] `flutter test` 전체 PASS (Phase 2b 60+ 추가 포함)
- [ ] iOS 시뮬레이터에서 앱 부팅 (`flutter run`)
- [ ] Android 에뮬레이터에서 앱 부팅
- [ ] `flutter build apk --debug` 성공
- [ ] `flutter build ios --no-codesign --debug` 성공

## 실기기 검증 (이후 Phase 3 통화 화면이 준비된 뒤에 수행)

- [ ] iOS 실기기: 마이크 권한 다이얼로그 표출 → 허용 시 STT 동작
- [ ] Android 실기기: RECORD_AUDIO 권한 다이얼로그 → 허용 시 STT 동작
- [ ] BT 이어폰 연결 시 TTS 라우팅 OK
- [ ] 전화 수신 인터럽션 감지 OK
- [ ] 오디오 세션: TTS 재생 시 다른 앱 음악 duck, STT 시 스피커로 전환

## 다음 Plan

- **Phase 3** — `PermissionScreen → HomeScreen → CallScreen → SummaryScreen → DetailScreen` UI 구현 + 코치마크/오프라인/바텀시트/A11y.
- **Phase 4** — 인터럽션/백그라운드 통합, 마이크로 리워드, 위기 UI 처리.
- **Phase 5** — E01~E34 QA 체크리스트, 통합 테스트, 릴리즈 준비.
