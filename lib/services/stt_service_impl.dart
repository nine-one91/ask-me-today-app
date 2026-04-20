// speech_to_text 기반 STT 어댑터. 외부 콜백을 broadcast StreamController로 재노출한다.

import 'dart:async';
import 'dart:ui';

import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'stt_service.dart';

class SttServiceImpl implements SttService {
  SttServiceImpl({stt.SpeechToText? engine})
      : _engine = engine ?? stt.SpeechToText();

  final stt.SpeechToText _engine;
  final _partial = StreamController<String>.broadcast();
  final _final = StreamController<String>.broadcast();
  final _errors = StreamController<SttError>.broadcast();

  @override
  Future<bool> initialize() async {
    return _engine.initialize(
      onStatus: (_) {},
      onError: (e) => _errors.add(
        SttError(
          kind: _mapErrorKind(e.errorMsg),
          message: e.errorMsg,
        ),
      ),
    );
  }

  @override
  Future<void> startListening({
    Duration listenFor = const Duration(seconds: 30),
    Duration pauseFor = const Duration(milliseconds: 1500),
    Locale locale = const Locale('ko', 'KR'),
  }) async {
    final country = locale.countryCode;
    final localeId =
        country == null ? locale.languageCode : '${locale.languageCode}_$country';
    await _engine.listen(
      listenFor: listenFor,
      pauseFor: pauseFor,
      localeId: localeId,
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
