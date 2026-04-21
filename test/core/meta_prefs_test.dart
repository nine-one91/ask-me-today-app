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
