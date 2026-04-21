// 통화 30초 미만 시 사용자가 종료 버튼을 누를 때 보여주는 바텀시트.
// 상태 없음, Riverpod 없음 — 단순 Future<Enum?> 반환.
import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

enum EndConfirmResult { continueCall, stop }

Future<EndConfirmResult?> showEndConfirmSheet(BuildContext context) {
  return showModalBottomSheet<EndConfirmResult>(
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
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF52525B),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(l.endConfirmTitle,
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(l.endConfirmBody,
                  style: Theme.of(ctx).textTheme.bodyMedium),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(ctx).pop(EndConfirmResult.continueCall),
                  child: Text(l.endConfirmContinue),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    Navigator.of(ctx).pop(EndConfirmResult.stop),
                child: Text(l.endConfirmStop,
                    style: const TextStyle(color: Color(0xFFA1A1AA))),
              ),
            ],
          ),
        ),
      );
    },
  );
}
