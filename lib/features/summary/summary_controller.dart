// lib/features/summary/summary_controller.dart
//
// 회고 draft 저장/버리기 + 마이크로 리워드 메시지 결정.
// 하지 않는 일: Hive 직접 접근, STT/TTS 제어.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/meta_prefs.dart';
import '../../data/models/retrospect.dart';
import '../../data/repositories/retrospect_repository.dart';

class SummaryController {
  SummaryController({
    required this.repo,
    required this.prefs,
    required this.now,
  });
  final RetrospectRepository repo;
  final MetaPrefs prefs;
  final DateTime Function() now;

  Future<bool> save(Retrospect draft) async {
    final res = await repo.save(draft);
    if (res.isErr) return false;
    await prefs.setRewardLastShown(now());
    return true;
  }

  String pickRewardMessage(AppLocalizations l, {required int consecutiveDays}) {
    if (consecutiveDays >= 3) return l.rewardDay3;
    if (consecutiveDays == 2) return l.rewardDay2;
    return l.rewardDefault;
  }
}

final summaryControllerProvider = Provider.autoDispose<SummaryController>((ref) {
  return SummaryController(
    repo: ref.watch(retrospectRepositoryProvider),
    prefs: ref.watch(metaPrefsProvider),
    now: DateTime.now,
  );
});
