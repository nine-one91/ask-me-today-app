// 오프라인 상태일 때 홈 화면 CTA 아래에 표시되는 알림 배너.

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/generated/app_localizations.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          const Icon(PhosphorIconsRegular.wifiSlash,
              size: 16, color: Color(0xFFF59E0B)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(l.homeOfflineBanner,
                style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
