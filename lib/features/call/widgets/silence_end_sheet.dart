// 15초 침묵 감지 시 ConfirmingEnd 상태에서 보여주는 바텀시트.
// 드래그 핸들 없음 (EndConfirmSheet와 의도적으로 다름). 상태·Riverpod 없음.
import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

enum SilenceEndResult { keepTalking, stopHere }

Future<SilenceEndResult?> showSilenceEndSheet(BuildContext context) {
  return showModalBottomSheet<SilenceEndResult>(
    context: context,
    backgroundColor: const Color(0xFF1A1A1D),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Text(l.silenceEndTitle,
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(l.silenceEndBody,
                  style: Theme.of(ctx).textTheme.bodyMedium),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(ctx).pop(SilenceEndResult.keepTalking),
                  child: Text(l.silenceEndContinue),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.of(ctx).pop(SilenceEndResult.stopHere),
                  child: Text(l.silenceEndStop),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
