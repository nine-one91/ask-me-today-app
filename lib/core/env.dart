// 환경 변수 단일 접근점. 우선순위: dart-define > .env > 기본값.
// .env는 pubspec의 assets에 선언되어 있어 rootBundle로 로드된다.

import 'package:flutter_dotenv/flutter_dotenv.dart';

class Env {
  Env._();

  static Future<void> load() => dotenv.load(fileName: '.env');

  static String _read(String key, {String fallback = ''}) {
    // dart-define 우선
    const defines = <String, String>{
      'OPENAI_API_KEY': String.fromEnvironment('OPENAI_API_KEY'),
      'OPENAI_MODEL': String.fromEnvironment('OPENAI_MODEL'),
      'FLAVOR': String.fromEnvironment('FLAVOR'),
    };
    final def = defines[key];
    if (def != null && def.isNotEmpty) return def;
    return dotenv.maybeGet(key) ?? fallback;
  }

  static String get openAiKey => _read('OPENAI_API_KEY');
  static String get openAiModel =>
      _read('OPENAI_MODEL', fallback: 'gpt-4o-mini');

  static Flavor get flavor {
    final v = _read('FLAVOR', fallback: 'dev');
    return Flavor.values.firstWhere(
      (f) => f.name == v,
      orElse: () => Flavor.dev,
    );
  }

  static bool get isDev => flavor == Flavor.dev;
}

enum Flavor { dev, prod }
