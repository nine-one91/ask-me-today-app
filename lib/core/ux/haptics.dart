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
