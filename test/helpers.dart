// test/helpers.dart
//
// 위젯 테스트 공통 헬퍼. MetaPrefs 인메모리 팩토리.

import 'dart:io';

import 'package:hive/hive.dart';

import 'package:ask_me_today/core/meta_prefs.dart';
import 'package:ask_me_today/data/hive_boxes.dart';

/// 테스트 전용 MetaPrefs를 반환한다. 모든 코치마크를 미리 seen으로 마킹해
/// 위젯 테스트 중 오버레이가 노출되지 않는다.
/// [boxSuffix]로 동시에 여러 파일에서 열어도 충돌하지 않는다.
Future<MetaPrefs> openSeenMetaPrefs({String boxSuffix = ''}) async {
  final name = '${HiveBoxes.appMeta}_test$boxSuffix';
  // Hive가 이미 초기화된 경우(다른 테스트 파일과 공유) 재초기화 없이 열기만 함.
  if (!Hive.isBoxOpen(name)) {
    final tempDir =
        await Directory.systemTemp.createTemp('meta_prefs_test$boxSuffix');
    try {
      Hive.init(tempDir.path);
    } catch (_) {
      // already initialized — ignore
    }
  }
  final box = await Hive.openBox<dynamic>(name);
  final prefs = MetaPrefs(box);
  // Pre-mark all known coachmarks so overlay never shows during tests.
  await prefs.markCoachmarkSeen('home_cta');
  await prefs.markCoachmarkSeen('call_first');
  return prefs;
}
