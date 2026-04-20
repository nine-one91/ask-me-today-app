// audio_session 기반 TTS/STT 카테고리 전환과 인터럽션 스트림 어댑터.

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
      impl._interruptions.add(
        InterruptionEvent(
          kind: e.begin ? InterruptionKind.began : InterruptionKind.ended,
          shouldResume: e.type == AudioInterruptionType.pause,
        ),
      );
    });
    return impl;
  }

  @override
  Future<void> configureForTts() async {
    await _session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionMode: AVAudioSessionMode.spokenAudio,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.duckOthers,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.speech,
          usage: AndroidAudioUsage.assistanceAccessibility,
        ),
        androidAudioFocusGainType:
            AndroidAudioFocusGainType.gainTransientMayDuck,
      ),
    );
    await _session.setActive(true);
  }

  @override
  Future<void> configureForStt() async {
    await _session.configure(
      AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
        avAudioSessionMode: AVAudioSessionMode.measurement,
        avAudioSessionCategoryOptions:
            AVAudioSessionCategoryOptions.defaultToSpeaker |
                AVAudioSessionCategoryOptions.allowBluetooth,
        androidAudioAttributes: const AndroidAudioAttributes(
          contentType: AndroidAudioContentType.speech,
          usage: AndroidAudioUsage.voiceCommunication,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
      ),
    );
    await _session.setActive(true);
  }

  @override
  Stream<InterruptionEvent> get interruptions => _interruptions.stream;

  Future<void> dispose() async {
    await _sub?.cancel();
    await _interruptions.close();
  }
}
