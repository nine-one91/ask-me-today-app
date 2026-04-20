// 모든 에러의 최상위. 계층: AppError
//   ├─ LlmError (7종)
//   ├─ RepoError (Hive)
//   └─ (후속 Phase) SttError / TtsError / PermissionError / NetworkError

sealed class AppError {
  const AppError(this.message);
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// LLM 계층 에러 — ARCHITECTURE §8.1과 1:1.
sealed class LlmError extends AppError {
  const LlmError(super.message);
}

final class LlmTimeout extends LlmError {
  const LlmTimeout() : super('LLM timeout');
}

final class LlmRateLimited extends LlmError {
  const LlmRateLimited(this.retryAfter) : super('LLM rate limited');
  final Duration? retryAfter;
}

final class LlmServerError extends LlmError {
  const LlmServerError(this.status) : super('LLM server error');
  final int status;
}

final class LlmUnauthorized extends LlmError {
  const LlmUnauthorized() : super('LLM unauthorized');
}

final class LlmBadResponse extends LlmError {
  const LlmBadResponse(this.raw) : super('LLM bad response');
  final String raw;
}

final class LlmNetwork extends LlmError {
  const LlmNetwork() : super('LLM network');
}

final class LlmUnknown extends LlmError {
  const LlmUnknown(super.message);
}

/// Repository 에러.
sealed class RepoError extends AppError {
  const RepoError(super.message);
}

final class RepoWriteFailed extends RepoError {
  const RepoWriteFailed(super.message);
}

final class RepoCorrupted extends RepoError {
  const RepoCorrupted(super.message);
}

final class RepoNotFound extends RepoError {
  const RepoNotFound(super.message);
}
