// 누적 침묵 시간 → 다음 행동 결정. ARCHITECTURE §24.2 구현체.

import 'timings.dart';

enum SilenceDecision {
  keepListening,
  softenPrompt1,
  softenPrompt2,
  proposeEnd,
}

SilenceDecision decideSilence({
  required Duration elapsedSilence,
  required bool firstTurn,
  required bool soften1Used,
  required bool soften2Used,
}) {
  if (elapsedSilence >= silenceEndProposal) return SilenceDecision.proposeEnd;
  if (!soften2Used && elapsedSilence >= silenceSoften2) {
    return SilenceDecision.softenPrompt2;
  }
  final soften1Threshold = firstTurn ? silenceSoften1FirstTurn : silenceSoften1;
  if (!soften1Used && elapsedSilence >= soften1Threshold) {
    return SilenceDecision.softenPrompt1;
  }
  return SilenceDecision.keepListening;
}

/// TTS로 읽어줄 완곡한 재촉 문구. (사용자 대면은 ARB로 옮길 예정 — ADR-018)
const softenPrompt1Text = '천천히 말해도 괜찮아.';
const softenPrompt2Text = '다음에 말할 준비 되면 얘기해줘.';
