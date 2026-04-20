import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/core/result.dart';
import 'package:ask_me_today/services/llm_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseSummary', () {
    test('유효 JSON 파싱', () {
      const raw = '''
{
  "summary": "회의 피로가 있었지만 팀과 정리했다.",
  "keywords": ["회의", "피로", "팀"],
  "mood": "😌"
}''';
      final res = LlmService.parseSummary(raw);
      expect(res.isOk, true);
      final sum = (res as Ok<Summary, LlmError>).value;
      expect(sum.keywords, ['회의', '피로', '팀']);
      expect(sum.mood, '😌');
    });

    test('코드블록 감싸진 JSON도 파싱', () {
      const raw =
          '```json\n{"summary":"s","keywords":["a","b","c"],"mood":"🙂"}\n```';
      expect(LlmService.parseSummary(raw).isOk, true);
    });

    test('keywords가 3개 미만이면 LlmBadResponse', () {
      const raw = '{"summary":"s","keywords":["a","b"],"mood":"🙂"}';
      final res = LlmService.parseSummary(raw);
      expect(res.isErr, true);
      expect((res as Err<Summary, LlmError>).error, isA<LlmBadResponse>());
    });

    test('완전 쓰레기 문자열도 LlmBadResponse', () {
      final res = LlmService.parseSummary('not json at all');
      expect(res.isErr, true);
    });
  });
}
