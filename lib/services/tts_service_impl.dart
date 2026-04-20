// flutter_tts 기반 TTS 어댑터. 엔진 콜백을 TtsEvent 스트림으로 재노출한다.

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
      _events.add(TtsEvent(kind: TtsEventKind.error, message: msg.toString()));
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
