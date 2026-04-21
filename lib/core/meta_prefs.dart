// lib/core/meta_prefs.dart
//
// app_meta 박스에 보관되는 UI 메타 상태(코치마크, 리워드, 마지막 오프닝 질문 등)
// 단일 접근점. 위젯/컨트롤러는 Hive를 직접 만지지 않는다.

import 'package:hive/hive.dart';

class MetaPrefs {
  MetaPrefs(this._box);
  final Box<dynamic> _box;

  static const _kCoachmarks = 'coachmarks';
  static const _kLastOpener = 'lastOpener';
  static const _kCaptionsAlwaysOn = 'captionsAlwaysOn';
  static const _kRewardLastShown = 'rewardLastShown';
  // errorBuzz는 두 개의 별도 키로 저장 (Hive untyped Map 직렬화 불안정 우회)
  static const _kErrorBuzzDate = 'errorBuzzDate';
  static const _kErrorBuzzCount = 'errorBuzzCount';

  bool hasSeenCoachmark(String key) {
    final raw = _box.get(_kCoachmarks);
    if (raw is List) return raw.cast<String>().contains(key);
    return false;
  }

  Future<void> markCoachmarkSeen(String key) async {
    final raw = _box.get(_kCoachmarks);
    final list = raw is List ? raw.cast<String>().toList() : <String>[];
    if (list.contains(key)) return;
    list.add(key);
    await _box.put(_kCoachmarks, list);
  }

  String? get lastOpener => _box.get(_kLastOpener) as String?;
  Future<void> setLastOpener(String value) => _box.put(_kLastOpener, value);

  bool get captionsAlwaysOn => (_box.get(_kCaptionsAlwaysOn) as bool?) ?? false;
  Future<void> setCaptionsAlwaysOn(bool value) =>
      _box.put(_kCaptionsAlwaysOn, value);

  DateTime? get rewardLastShown {
    final raw = _box.get(_kRewardLastShown);
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  Future<void> setRewardLastShown(DateTime when) =>
      _box.put(_kRewardLastShown, when.toIso8601String());

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  bool canBuzzError(DateTime now) {
    final date = _box.get(_kErrorBuzzDate) as String?;
    final count = (_box.get(_kErrorBuzzCount) as int?) ?? 0;
    if (date != _ymd(now)) return true;
    return count < 3;
  }

  Future<void> recordErrorBuzz(DateTime now) async {
    final ymd = _ymd(now);
    final storedDate = _box.get(_kErrorBuzzDate) as String?;
    final prevCount = (storedDate == ymd)
        ? ((_box.get(_kErrorBuzzCount) as int?) ?? 0)
        : 0;
    // count first, date second: torn write leaves old date with new count → canBuzzError treats as new day (safer)
    await _box.put(_kErrorBuzzCount, prevCount + 1);
    await _box.put(_kErrorBuzzDate, ymd);
  }
}
