// lib/features/summary/summary_screen.dart
//
// 회고 draft 표시 + 저장/버리기. draft는 라우트 인자로 전달받는다(autoDispose CallController가 이미 소멸).
// 하지 않는 일: CallController 참조, Hive 직접 접근.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router.dart';
import '../../data/models/retrospect.dart';
import 'summary_controller.dart';

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key, required this.draft});
  final Retrospect? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ctrl = ref.read(summaryControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              if (draft != null && draft!.mood.isNotEmpty)
                Center(
                  child: Text(draft!.mood,
                      style: const TextStyle(fontSize: 48)),
                ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  draft == null ? l.summaryFailedTitle : l.summaryTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 16),
              if (draft == null)
                Text(l.summaryFailedBody,
                    style: Theme.of(context).textTheme.bodyMedium)
              else ...[
                Text(draft!.summary,
                    style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: draft!.keywords
                      .map((k) => Text('#$k',
                          style: const TextStyle(
                              color: Color(0xFF7FFFD4),
                              fontSize: 12,
                              fontWeight: FontWeight.w500)))
                      .toList(),
                ),
              ],
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context)
                          .pushNamedAndRemoveUntil(
                              AppRoutes.home, (_) => false),
                      child: Text(l.summaryDiscard),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (draft != null)
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          final navigator = Navigator.of(context);
                          final messenger = ScaffoldMessenger.of(context);
                          final failedMsg = l.toastSaveFailed;
                          final ok = await ctrl.save(draft!);
                          if (!context.mounted) return;
                          if (ok) {
                            unawaited(navigator.pushNamedAndRemoveUntil(
                                AppRoutes.home, (_) => false));
                          } else {
                            messenger.showSnackBar(
                                SnackBar(content: Text(failedMsg)));
                          }
                        },
                        child: Text(l.summarySave),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
