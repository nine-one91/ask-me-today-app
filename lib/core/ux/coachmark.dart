// lib/core/ux/coachmark.dart
//
// 단발성 말풍선 1회 노출. MetaPrefs에 seen 플래그 기록.
// 호출 측: addPostFrameCallback에서 maybeShowCoachmark(...).
// 자동 해제 후에도 OverlayEntry가 살아있으면 안전하게 무시한다.

import 'dart:async';

import 'package:flutter/material.dart';

import '../meta_prefs.dart';

Future<void> maybeShowCoachmark({
  required BuildContext context,
  required MetaPrefs prefs,
  required String key,
  required String message,
  Duration autoDismissAfter = const Duration(seconds: 3),
}) async {
  if (prefs.hasSeenCoachmark(key)) return;
  await prefs.markCoachmarkSeen(key);
  if (!context.mounted) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(builder: (ctx) {
    return Positioned(
      bottom: 120,
      left: 32,
      right: 32,
      child: Material(
        color: const Color(0xFFF4F4F5),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF0E0E10), fontSize: 13)),
        ),
      ),
    );
  });
  Overlay.of(context, rootOverlay: true).insert(entry);
  Timer(autoDismissAfter, () {
    if (entry.mounted) entry.remove();
  });
}
