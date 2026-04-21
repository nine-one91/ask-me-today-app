// 통화 종료 버튼. 햅틱 후 onTap 콜백을 호출한다.

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/ux/haptics.dart';

class EndButton extends StatelessWidget {
  const EndButton({super.key, required this.onTap});
  final Future<void> Function() onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l.callEndA11y,
      child: Material(
        color: const Color(0xFFEF4444),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () async {
            await Haptics.endTap();
            await onTap();
          },
          child: const SizedBox(
            width: 72,
            height: 72,
            child: Icon(PhosphorIconsFill.phoneDisconnect,
                color: Colors.white, size: 32),
          ),
        ),
      ),
    );
  }
}
