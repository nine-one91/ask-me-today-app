// 회고 1건을 표시하는 목록 타일. 날짜 뱃지·요약·키워드·통화 시간을 포함한다.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../data/models/retrospect.dart';

class RetrospectTile extends StatelessWidget {
  const RetrospectTile({super.key, required this.retrospect, this.onTap});
  final Retrospect retrospect;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = retrospect;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1D),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DateBadge(date: r.createdAt),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.summary.isEmpty ? AppLocalizations.of(context).homeRawOnlyPlaceholder : r.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (r.keywords.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: r.keywords
                          .map((k) => Text('#$k',
                              style: const TextStyle(
                                  color: Color(0xFF7FFFD4),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500)))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    r.mood.isEmpty
                        ? '${math.max(1, (r.durationSec / 60).ceil())}분'
                        : '${math.max(1, (r.durationSec / 60).ceil())}분 · ${r.mood}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.date});
  final DateTime date;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF7FFFD4), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${date.day}',
              style: const TextStyle(
                  color: Color(0xFFF4F4F5),
                  fontWeight: FontWeight.w500,
                  fontSize: 14)),
          Text('${date.month}월',
              style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 11)),
        ],
      ),
    );
  }
}
