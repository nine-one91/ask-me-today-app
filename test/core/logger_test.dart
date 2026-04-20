import 'package:ask_me_today/core/logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('masking', () {
    test('앞 6자만 남기고 나머지 ***', () {
      expect('오늘 회의가 길어서 힘들었어'.maskedPreview(), '오늘 회의가 ***');
    });

    test('6자 이하 원문은 그대로 (마스킹 무의미)', () {
      expect('짧다'.maskedPreview(), '짧다');
      expect('여섯글자임다'.maskedPreview(), '여섯글자임다');
    });

    test('공백 정리', () {
      expect('  hello  world  '.maskedPreview(), 'hello ***');
    });
  });

  group('AppLogger', () {
    test('debug 레벨에서 info 호출해도 throw 안 함', () {
      final log = AppLogger(level: LogLevel.debug);
      expect(() => log.info('boot'), returnsNormally);
    });

    test('level off면 아무것도 안 찍고 throw 안 함', () {
      final log = AppLogger(level: LogLevel.off);
      expect(() => log.info('x'), returnsNormally);
      expect(() => log.error('y'), returnsNormally);
    });
  });
}
