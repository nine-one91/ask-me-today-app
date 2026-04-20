// lib/core/router.dart
//
// 명명 라우트 단일 정의. onGenerateRoute는 Task 13에서 모든 스크린이 구현된 뒤 추가한다.

class AppRoutes {
  AppRoutes._();
  static const permission = '/permission';
  static const home = '/';
  static const call = '/call';
  static const summary = '/summary';
  static const detail = '/detail'; // arguments: retrospect id (String)
}
