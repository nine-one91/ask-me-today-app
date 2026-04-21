// 회고가 없을 때 홈 화면에 표시되는 빈 상태 컴포넌트.

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/generated/app_localizations.dart';

class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          const Icon(PhosphorIconsRegular.phoneCall,
              size: 64, color: Color(0xFF52525B)),
          const SizedBox(height: 16),
          Text(l.homeEmptyTitle,
              style: const TextStyle(
                  color: Color(0xFFA1A1AA),
                  fontSize: 15,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(l.homeEmptySubtitle,
              style: const TextStyle(color: Color(0xFF52525B), fontSize: 13)),
        ],
      ),
    );
  }
}
