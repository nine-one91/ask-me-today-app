// 통화 시작 전 카운트다운 화면. 숫자와 취소 버튼을 표시한다.

import 'package:flutter/material.dart';

import '../../../core/l10n/generated/app_localizations.dart';

class CountdownOrb extends StatelessWidget {
  const CountdownOrb({super.key, required this.value, required this.onCancel});
  final int value;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            child: TextButton(
              onPressed: onCancel,
              child: Text(l.callCountdownCancel,
                  style: const TextStyle(color: Color(0xFFA1A1AA))),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$value',
                    style: const TextStyle(
                        color: Color(0xFF7FFFD4),
                        fontSize: 120,
                        fontWeight: FontWeight.w400)),
                const SizedBox(height: 16),
                Text(l.callCountdownCaption,
                    style:
                        const TextStyle(color: Color(0xFF52525B), fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
