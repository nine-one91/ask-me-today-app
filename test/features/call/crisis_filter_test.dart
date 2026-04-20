import 'package:ask_me_today/features/call/crisis_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('detectCrisis', () {
    test('자해 관련 키워드 감지', () {
      expect(detectCrisis('그냥 죽고 싶어'), true);
      expect(detectCrisis('자해하고 싶다'), true);
    });
    test('자살 관련 키워드 감지 (띄어쓰기/조사 변형)', () {
      expect(detectCrisis('자살 생각이 든다'), true);
      expect(detectCrisis('살고 싶지 않아'), true);
    });
    test('폭력 피해 진술 감지', () {
      expect(detectCrisis('누가 나를 때렸어'), true);
    });
    test('긍정 문장은 감지 안 함', () {
      expect(detectCrisis('오늘 회의가 잘 끝났어'), false);
      expect(detectCrisis('좀 피곤하지만 괜찮아'), false);
    });
    test('빈/공백 텍스트는 false', () {
      expect(detectCrisis(''), false);
      expect(detectCrisis('   '), false);
    });
    test('normalize: 과도한 공백/구두점 무시', () {
      expect(detectCrisis('죽  고   싶어...'), true);
    });
  });
}
