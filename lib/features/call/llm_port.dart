// CallController가 의존하는 LLM 포트. 직접 LlmService에 결합하면
// 테스트가 HTTP 모킹까지 내려가므로, 이 어댑터를 둬 시그니처만 노출한다.

import '../../core/errors/app_error.dart';
import '../../core/result.dart';
import '../../data/models/message.dart';
import '../../services/llm_service.dart' as svc;

abstract class LlmPort {
  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  });
  Future<Result<svc.Summary, LlmError>> summarize(List<Message> history);
}

class LlmServiceAdapter implements LlmPort {
  LlmServiceAdapter(this._s);
  final svc.LlmService _s;

  @override
  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  }) =>
      _s.reply(history: history, elapsed: elapsed, closing: closing);

  @override
  Future<Result<svc.Summary, LlmError>> summarize(List<Message> history) =>
      _s.summarize(history);
}
