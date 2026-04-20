// OpenAI Chat Completions 호출 + 응답 파싱. 이 파일만 LLM을 부를 수 있다.
// (ARCHITECTURE §4 CRITICAL.)

import 'dart:convert';

import '../core/errors/app_error.dart';
import '../core/result.dart';

class Summary {
  const Summary({
    required this.summary,
    required this.keywords,
    required this.mood,
  });

  final String summary;
  final List<String> keywords;
  final String mood;
}

class LlmService {
  LlmService();

  static Result<Summary, LlmError> parseSummary(String raw) {
    final cleaned = _stripCodeFence(raw).trim();
    try {
      final dynamic obj = jsonDecode(cleaned);
      if (obj is! Map<String, dynamic>) return Err(LlmBadResponse(raw));
      final summary = obj['summary'];
      final keywords = obj['keywords'];
      final mood = obj['mood'];
      if (summary is! String || summary.isEmpty) {
        return Err(LlmBadResponse(raw));
      }
      if (keywords is! List || keywords.length < 3) {
        return Err(LlmBadResponse(raw));
      }
      if (mood is! String || mood.isEmpty) return Err(LlmBadResponse(raw));
      return Ok(Summary(
        summary: summary,
        keywords: keywords.cast<String>().take(3).toList(),
        mood: mood,
      ));
    } catch (_) {
      return Err(LlmBadResponse(raw));
    }
  }

  static String _stripCodeFence(String s) {
    final fence = RegExp(r'^```(?:json)?\s*|\s*```$', multiLine: true);
    return s.replaceAll(fence, '');
  }
}
