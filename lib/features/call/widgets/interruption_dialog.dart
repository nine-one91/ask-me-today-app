// Paused 상태(전화·알람 인터럽션)에서 복귀 시 보여주는 다이얼로그.
// Material AlertDialog로 A11y 시맨틱 무료 확보. 상태·Riverpod 없음.
import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

enum InterruptionChoice { resume, saveSoFar, discard }

Future<InterruptionChoice?> showInterruptionDialog(BuildContext context) {
  return showDialog<InterruptionChoice>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      return AlertDialog(
        backgroundColor: const Color(0xFF1A1A1D),
        title: Text(l.interruptionTitle),
        content: Text(l.interruptionBody),
        actionsAlignment: MainAxisAlignment.end,
        actions: [
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop(InterruptionChoice.resume),
            child: Text(l.interruptionResume),
          ),
          OutlinedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(InterruptionChoice.saveSoFar),
            child: Text(l.interruptionSaveSoFar),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(ctx).pop(InterruptionChoice.discard),
            child: Text(l.interruptionDiscard,
                style: const TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      );
    },
  );
}
