// lib/core/router.dart
//
// 명명 라우트 단일 정의 + onGenerateRoute.

import 'package:flutter/material.dart';

import '../data/models/retrospect.dart';
import '../features/call/call_screen.dart';
import '../features/detail/detail_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/permission_screen.dart';
import '../features/summary/summary_screen.dart';

class AppRoutes {
  AppRoutes._();
  static const permission = '/permission';
  static const home = '/';
  static const call = '/call';
  static const summary = '/summary';
  static const detail = '/detail'; // arguments: retrospect id (String)
}

Route<dynamic> onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.permission:
      return MaterialPageRoute(builder: (_) => const PermissionScreen());
    case AppRoutes.home:
      return MaterialPageRoute(builder: (_) => const HomeScreen());
    case AppRoutes.call:
      return MaterialPageRoute(builder: (_) => const CallScreen());
    case AppRoutes.summary:
      final draft = settings.arguments as Retrospect?;
      return MaterialPageRoute(builder: (_) => SummaryScreen(draft: draft));
    case AppRoutes.detail:
      final id = settings.arguments as String;
      return MaterialPageRoute(builder: (_) => DetailScreen(retrospectId: id));
    default:
      return MaterialPageRoute(builder: (_) => const HomeScreen());
  }
}
