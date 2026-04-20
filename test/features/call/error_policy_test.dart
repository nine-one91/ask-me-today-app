import 'package:ask_me_today/core/errors/app_error.dart';
import 'package:ask_me_today/features/call/error_policy.dart';
import 'package:ask_me_today/features/call/timings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decideLlmAction', () {
    test('LlmTimeout retry<2면 retry 백오프 0.5s→1s', () {
      final a0 = decideLlmAction(const LlmTimeout(), retryCount: 0);
      expect(a0.kind, LlmActionKind.retry);
      expect(a0.delay, llmBackoffBase);
      final a1 = decideLlmAction(const LlmTimeout(), retryCount: 1);
      expect(a1.kind, LlmActionKind.retry);
      expect(a1.delay, const Duration(seconds: 1));
    });

    test('LlmTimeout retry>=2면 dropToListening', () {
      final a = decideLlmAction(const LlmTimeout(), retryCount: 2);
      expect(a.kind, LlmActionKind.dropToListening);
    });

    test('429 RateLimited는 retryAfter 대기 후 retry 1회 (retry<1)', () {
      const err = LlmRateLimited(Duration(seconds: 3));
      final a0 = decideLlmAction(err, retryCount: 0);
      expect(a0.kind, LlmActionKind.retry);
      expect(a0.delay, const Duration(seconds: 3));
      final a1 = decideLlmAction(err, retryCount: 1);
      expect(a1.kind, LlmActionKind.dropToListening);
    });

    test('5xx는 지수 백오프 재시도 2회까지', () {
      expect(decideLlmAction(const LlmServerError(503), retryCount: 0).kind,
          LlmActionKind.retry);
      expect(decideLlmAction(const LlmServerError(503), retryCount: 1).kind,
          LlmActionKind.retry);
      expect(decideLlmAction(const LlmServerError(503), retryCount: 2).kind,
          LlmActionKind.dropToListening);
    });

    test('401 Unauthorized는 Fatal', () {
      expect(decideLlmAction(const LlmUnauthorized(), retryCount: 0).kind,
          LlmActionKind.fatal);
    });

    test('LlmBadResponse는 1회 재시도 후 drop', () {
      expect(decideLlmAction(const LlmBadResponse('x'), retryCount: 0).kind,
          LlmActionKind.retry);
      expect(decideLlmAction(const LlmBadResponse('x'), retryCount: 1).kind,
          LlmActionKind.dropToListening);
    });

    test('LlmNetwork는 즉시 dropToListening', () {
      expect(decideLlmAction(const LlmNetwork(), retryCount: 0).kind,
          LlmActionKind.dropToListening);
    });
  });
}
