// OpenAI Chat Completions 호출 + 응답 파싱. 이 파일만 LLM을 부를 수 있다.
// (ARCHITECTURE §4 CRITICAL.)

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/errors/app_error.dart';
import '../core/result.dart';
import '../data/models/message.dart';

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
  LlmService({
    required http.Client client,
    required String apiKey,
    required String model,
    Duration timeout = const Duration(seconds: 10),
    Uri? endpoint,
  })  : _client = client,
        _apiKey = apiKey,
        _model = model,
        _timeout = timeout,
        _endpoint =
            endpoint ?? Uri.parse('https://api.openai.com/v1/chat/completions');

  final http.Client _client;
  final String _apiKey;
  final String _model;
  final Duration _timeout;
  final Uri _endpoint;

  Future<Result<String, LlmError>> reply({
    required List<Message> history,
    required Duration elapsed,
    required bool closing,
  }) async {
    final body = jsonEncode({
      'model': _model,
      'temperature': 0.8,
      'max_tokens': 120,
      'messages': history.map((m) => m.toJson()).toList(),
    });
    return _call<String>(body, (obj) {
      final choices = obj['choices'] as List<dynamic>;
      final first = choices.first as Map<String, dynamic>;
      final message = first['message'] as Map<String, dynamic>;
      return (message['content'] as String).trim();
    });
  }

  Future<Result<Summary, LlmError>> summarize(List<Message> history) async {
    final body = jsonEncode({
      'model': _model,
      'temperature': 0.3,
      'max_tokens': 400,
      'response_format': {'type': 'json_object'},
      'messages': history.map((m) => m.toJson()).toList(),
    });
    final raw = await _call<String>(body, (obj) {
      final choices = obj['choices'] as List<dynamic>;
      final first = choices.first as Map<String, dynamic>;
      final message = first['message'] as Map<String, dynamic>;
      return message['content'] as String;
    });
    return raw.when(
      ok: parseSummary,
      err: Err<Summary, LlmError>.new,
    );
  }

  Future<Result<T, LlmError>> _call<T>(
    String body,
    T Function(Map<String, dynamic> obj) mapOk,
  ) async {
    try {
      final res = await _client
          .post(
            _endpoint,
            headers: {
              'content-type': 'application/json',
              'authorization': 'Bearer $_apiKey',
            },
            body: body,
          )
          .timeout(_timeout);

      switch (res.statusCode) {
        case 200:
          final obj = jsonDecode(res.body) as Map<String, dynamic>;
          return Ok(mapOk(obj));
        case 401:
          return const Err(LlmUnauthorized());
        case 429:
          final hdr = res.headers['retry-after'];
          final secs = int.tryParse(hdr ?? '');
          return Err(LlmRateLimited(
            secs == null ? null : Duration(seconds: secs),
          ));
        default:
          if (res.statusCode >= 500) return Err(LlmServerError(res.statusCode));
          return Err(LlmUnknown('status ${res.statusCode}'));
      }
    } on TimeoutException {
      return const Err(LlmTimeout());
    } on FormatException catch (e) {
      return Err(LlmBadResponse(e.message));
    } catch (_) {
      return const Err(LlmNetwork());
    }
  }

  // 요약 JSON 파서 — reply에서도 재사용할 수 있게 static 유지.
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
