// LlmError → 다음 행동 결정. CallController는 Thinking 상태에서 이 정책을
// 한 번만 참조해 전이한다. ARCHITECTURE §7.2 Thinking 행 + §8 표 구현.

import '../../core/errors/app_error.dart';
import 'timings.dart';

enum LlmActionKind { retry, dropToListening, fatal }

class LlmAction {
  const LlmAction({required this.kind, this.delay = Duration.zero});
  final LlmActionKind kind;
  final Duration delay;
}

LlmAction decideLlmAction(LlmError err, {required int retryCount}) {
  return switch (err) {
    LlmUnauthorized() => const LlmAction(kind: LlmActionKind.fatal),
    LlmNetwork() => const LlmAction(kind: LlmActionKind.dropToListening),
    LlmRateLimited(:final retryAfter) => retryCount < 1
        ? LlmAction(
            kind: LlmActionKind.retry,
            delay: retryAfter ?? const Duration(seconds: 1),
          )
        : const LlmAction(kind: LlmActionKind.dropToListening),
    LlmBadResponse() => retryCount < 1
        ? const LlmAction(kind: LlmActionKind.retry)
        : const LlmAction(kind: LlmActionKind.dropToListening),
    LlmTimeout() || LlmServerError() => retryCount < 2
        ? LlmAction(kind: LlmActionKind.retry, delay: _backoff(retryCount))
        : const LlmAction(kind: LlmActionKind.dropToListening),
    LlmUnknown() => const LlmAction(kind: LlmActionKind.dropToListening),
  };
}

Duration _backoff(int retryCount) {
  return llmBackoffBase * (1 << retryCount);
}
