// 통화 상태 변화 시 SemanticsService.sendAnnouncement에 위임. 150ms debounce로 같은 메시지 중복 차단.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

class SemanticsAnnouncer {
  String? _last;
  Timer? _debounce;

  /// [context]는 현재 활성 FlutterView를 얻기 위해 사용된다.
  void announce(BuildContext context, String message) {
    if (message == _last) return;
    final view = View.of(context); // resolve eagerly — FlutterView is long-lived, safe to close over
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), () {
      _last = message;
      SemanticsService.sendAnnouncement(view, message, TextDirection.ltr);
    });
  }

  void dispose() {
    _debounce?.cancel();
  }
}
