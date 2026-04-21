// 앱 홈 화면. 헤더 카피·CTA·오프라인 배너·회고 목록을 렌더한다.
// 상태 읽기만 하며, 네비게이션 전이는 AppRoutes 경유.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router.dart';
import '../../core/ux/coachmark.dart';
import '../../core/ux/haptics.dart';
import '../call/openers.dart';
import 'home_controller.dart';
import 'widgets/empty_state.dart';
import 'widgets/offline_banner.dart';
import 'widgets/retrospect_tile.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      maybeShowCoachmark(
        context: context,
        prefs: ref.read(metaPrefsProvider),
        key: 'home_cta',
        message: AppLocalizations.of(context).homeCoachmark,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final list = ref.watch(retrospectsProvider);
    final onlineAsync = ref.watch(onlineProvider);
    final online = onlineAsync.maybeWhen(data: (v) => v, orElse: () => true);
    final now = DateTime.now();
    final lastAt = list.maybeWhen(
      data: (rs) => rs.isEmpty ? null : rs.first.createdAt,
      orElse: () => null,
    );
    final slot = headerSlotFor(now: now, lastRetrospectAt: lastAt);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: list.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(child: Text(l.homeError)),
            data: (items) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_headerText(l, slot),
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(_subText(l, slot, now),
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: FilledButton(
                    onPressed: online
                        ? () async {
                            await Haptics.ctaTap();
                            if (context.mounted) {
                              unawaited(Navigator.of(context).pushNamed(AppRoutes.call));
                            }
                          }
                        : null,
                    child: Text(l.homeCtaPrimary),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l.homeCtaHint,
                  style: const TextStyle(color: Color(0xFF52525B), fontSize: 13),
                ),
                if (!online) const OfflineBanner(),
                const SizedBox(height: 24),
                if (items.isEmpty)
                  const Expanded(child: HomeEmptyState())
                else ...[
                  Text(l.homePastSection,
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      itemBuilder: (_, i) => RetrospectTile(
                        retrospect: items[i],
                        onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.detail,
                            arguments: items[i].id),
                      ),
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemCount: items.length,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _headerText(AppLocalizations l, TimeSlot slot) => switch (slot) {
        TimeSlot.morning => l.homeHeaderMorning,
        TimeSlot.day => l.homeHeaderDay,
        TimeSlot.evening => l.homeHeaderEvening,
        TimeSlot.night => l.homeHeaderNight,
        TimeSlot.returning3d => l.homeHeaderReturn3d,
        TimeSlot.returning7d => l.homeHeaderReturn7d,
      };

  String _subText(AppLocalizations l, TimeSlot slot, DateTime now) {
    final dateStr = DateFormat('y년 M월 d일 EEEE', 'ko').format(now);
    return switch (slot) {
      TimeSlot.morning => '$dateStr · ${l.homeSubMorning}',
      TimeSlot.day => '$dateStr · ${l.homeSubDay}',
      TimeSlot.evening => '$dateStr · ${l.homeSubEvening}',
      TimeSlot.night => '$dateStr · ${l.homeSubNight}',
      TimeSlot.returning3d => l.homeSubReturn3d,
      TimeSlot.returning7d => l.homeSubReturn7d,
    };
  }
}
