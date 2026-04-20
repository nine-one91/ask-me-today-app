import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/core/result.dart';
import 'package:ask_me_today/data/models/message.dart';
import 'package:ask_me_today/services/llm_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

class _MockClient extends Mock implements http.Client {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uri.parse('https://x'));
  });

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

  group('LlmService.reply HTTP', () {
    test('200 OK → Ok(String)', () async {
      final client = _MockClient();
      when(() => client.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async => http.Response(
            '{"choices":[{"message":{"content":"오늘 하루 어땠어?"}}]}',
            200,
            headers: const {'content-type': 'application/json'},
          ));

      final svc = LlmService(
        client: client,
        apiKey: 'sk-test',
        model: 'gpt-4o-mini',
      );
      final res = await svc.reply(
        history: const [Message(role: 'system', content: 'sys')],
        elapsed: const Duration(seconds: 10),
        closing: false,
      );
      expect(res.isOk, true);
      expect((res as Ok<String, LlmError>).value, '오늘 하루 어땠어?');
    });

    test('401 → LlmUnauthorized', () async {
      final client = _MockClient();
      when(() => client.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer(
        (_) async => http.Response('{"error":"bad key"}', 401),
      );
      final svc = LlmService(
        client: client,
        apiKey: 'bad',
        model: 'gpt-4o-mini',
      );
      final res = await svc.reply(
        history: const [],
        elapsed: Duration.zero,
        closing: false,
      );
      expect(res.isErr, true);
      expect((res as Err<String, LlmError>).error, isA<LlmUnauthorized>());
    });

    test('429 Retry-After 반영', () async {
      final client = _MockClient();
      when(() => client.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async => http.Response(
            '{}',
            429,
            headers: const {'retry-after': '3'},
          ));
      final svc = LlmService(
        client: client,
        apiKey: 'k',
        model: 'gpt-4o-mini',
      );
      final res = await svc.reply(
        history: const [],
        elapsed: Duration.zero,
        closing: false,
      );
      expect(res.isErr, true);
      final err = (res as Err<String, LlmError>).error as LlmRateLimited;
      expect(err.retryAfter, const Duration(seconds: 3));
    });

    test('500 → LlmServerError', () async {
      final client = _MockClient();
      when(() => client.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) async => http.Response('boom', 503));
      final svc = LlmService(
        client: client,
        apiKey: 'k',
        model: 'gpt-4o-mini',
      );
      final res = await svc.reply(
        history: const [],
        elapsed: Duration.zero,
        closing: false,
      );
      expect((res as Err<String, LlmError>).error, isA<LlmServerError>());
    });

    test('Timeout → LlmTimeout', () async {
      final client = _MockClient();
      when(() => client.post(
            any(),
            headers: any(named: 'headers'),
            body: any(named: 'body'),
          )).thenAnswer((_) => Future<http.Response>.delayed(
            const Duration(seconds: 30),
            () => http.Response('', 200),
          ));
      final svc = LlmService(
        client: client,
        apiKey: 'k',
        model: 'gpt-4o-mini',
        timeout: const Duration(milliseconds: 50),
      );
      final res = await svc.reply(
        history: const [],
        elapsed: Duration.zero,
        closing: false,
      );
      expect((res as Err<String, LlmError>).error, isA<LlmTimeout>());
    });
  });
}
