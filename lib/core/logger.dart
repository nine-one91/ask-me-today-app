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
    return '${trimmed.substring(0, 6).trimRight()} ***';
  }
}
