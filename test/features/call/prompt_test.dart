import 'package:ask_me_today/features/call/prompt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildSystemPrompt', () {
    test('반말·공감·꼬리질문·2문장·판단금지 규칙 포함', () {
      final p = buildSystemPrompt(
        elapsed: const Duration(seconds: 30),
        closing: false,
        crisisMode: false,
      );
      expect(p, contains('반말'));
      expect(p, contains('공감'));
      expect(p, contains('꼬리질문'));
      expect(p, contains('2문장'));
      expect(p, anyOf(contains('판단'), contains('충고'), contains('조언')));
      expect(p, contains('금지'));
    });

    test('closing=true면 마무리 단계 규칙 포함', () {
      final p = buildSystemPrompt(
        elapsed: const Duration(minutes: 2, seconds: 40),
        closing: true,
        crisisMode: false,
      );
      expect(p, contains('마무리'));
    });

    test('crisisMode=true면 질문 생성 금지 규칙 포함', () {
      final p = buildSystemPrompt(
        elapsed: Duration.zero,
        closing: false,
        crisisMode: true,
      );
      expect(p, contains('질문'));
      expect(p, contains('금지'));
    });

    test('elapsed 초 단위를 프롬프트에 포함', () {
      final p = buildSystemPrompt(
        elapsed: const Duration(seconds: 87),
        closing: false,
        crisisMode: false,
      );
      expect(p, contains('87'));
    });
  });

  group('buildSummarizePrompt', () {
    test('JSON 스키마 명시 (summary/keywords/mood)', () {
      final p = buildSummarizePrompt();
      expect(p, contains('summary'));
      expect(p, contains('keywords'));
      expect(p, contains('mood'));
      expect(p, contains('JSON'));
    });
  });
}
