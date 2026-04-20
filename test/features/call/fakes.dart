// CallController 단위 테스트용 Fake 서비스들. 외부 SDK 없이 이벤트 주입·호출
// 검증이 가능하도록 내부 StreamController + 호출 로그를 제공한다.

import 'dart:async';
import 'dart:ui';

import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/core/result.dart';
import 'package:ask_me_today/data/models/message.dart';
import 'package:ask_me_today/features/call/llm_port.dart';
import 'package:ask_me_today/services/audio_session_service.dart';
import 'package:ask_me_today/services/connectivity_service.dart';
import 'package:ask_me_today/services/llm_service.dart' show Summary;
import 'package:ask_me_today/services/permission_service.dart';
import 'package:ask_me_today/services/stt_service.dart';
import 'package:ask_me_today/services/tts_service.dart';
import 'package:ask_me_today/services/wakelock_controller.dart';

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

class FakeLlmPort implements LlmPort {
  Future<Result<String, LlmError>> Function(
    List<Message> history,
    Duration elapsed,
    bool closing,
  )? onReply;
  Future<Result<Summary, LlmError>> Function(List<Message> history)? onSummarize;

  final List<List<Message>> replyHistories = [];
  final List<List<Message>> summarizeHistories = [];

  @override
  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  }) {
    replyHistories.add(List.unmodifiable(history));
    return onReply?.call(history, elapsed, closing) ??
        Future.value(const Ok('응, 계속 얘기해줘.'));
  }

  @override
  Future<Result<Summary, LlmError>> summarize(List<Message> history) {
    summarizeHistories.add(List.unmodifiable(history));
    return onSummarize?.call(history) ??
        Future.value(const Ok(Summary(
          summary: '요약 샘플.',
          keywords: ['a', 'b', 'c'],
          mood: '🙂',
        )));
  }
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

class FakeWakelock implements WakelockController {
  bool enabled = false;
  int enableCount = 0;
  int disableCount = 0;

  @override
  Future<void> enable() async {
    enabled = true;
    enableCount++;
  }

  @override
  Future<void> disable() async {
    enabled = false;
    disableCount++;
  }
}
