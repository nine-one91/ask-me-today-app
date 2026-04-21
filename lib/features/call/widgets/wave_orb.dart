// 통화 화면 중앙 오브. CallState의 변종을 받아 외곽 링/내부 텍스트만 바꾼다.
// 애니메이션은 MediaQuery.disableAnimations 시 생략.

import 'package:flutter/material.dart';

enum OrbMode { aiSpeaking, listening, thinking, paused, error }

class WaveOrb extends StatefulWidget {
  const WaveOrb({super.key, required this.mode, this.statusText});
  final OrbMode mode;
  final String? statusText;

  @override
  State<WaveOrb> createState() => _WaveOrbState();
}

class _WaveOrbState extends State<WaveOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.of(context).disableAnimations;
    _syncTicker();
  }

  @override
  void didUpdateWidget(WaveOrb old) {
    super.didUpdateWidget(old);
    _syncTicker();
  }

  void _syncTicker() {
    final shouldAnimate = widget.mode == OrbMode.aiSpeaking && !_reduce;
    if (shouldAnimate && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!shouldAnimate && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringColor = switch (widget.mode) {
      OrbMode.aiSpeaking || OrbMode.listening || OrbMode.thinking =>
        const Color(0xFF7FFFD4),
      OrbMode.paused => const Color(0xFF52525B),
      OrbMode.error => const Color(0xFFEF4444),
    };
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final scale = (widget.mode == OrbMode.aiSpeaking && !_reduce)
            ? (0.95 + 0.10 * _ctrl.value)
            : 1.0;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 220,
            height: 220,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A1A1D),
              border: Border.all(color: ringColor, width: 2),
            ),
            child: Text(
              widget.statusText ?? '',
              style: const TextStyle(
                  color: Color(0xFFF4F4F5),
                  fontSize: 18,
                  fontWeight: FontWeight.w500),
            ),
          ),
        );
      },
    );
  }
}
