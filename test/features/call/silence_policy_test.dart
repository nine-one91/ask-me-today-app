import 'package:ask_me_today/features/call/silence_policy.dart';
import 'package:ask_me_today/features/call/timings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decideSilence', () {
    test('soften1 미만이면 keepListening', () {
      final d = decideSilence(
        elapsedSilence: const Duration(seconds: 3),
        firstTurn: false,
        soften1Used: false,
        soften2Used: false,
      );
      expect(d, SilenceDecision.keepListening);
    });

    test('soften1 도달 & 미사용이면 softenPrompt1 (firstTurn 아님)', () {
      final d = decideSilence(
        elapsedSilence: silenceSoften1,
        firstTurn: false,
        soften1Used: false,
        soften2Used: false,
      );
      expect(d, SilenceDecision.softenPrompt1);
    });

    test('firstTurn이면 soften1Duration이 6초로 완화', () {
      expect(
        decideSilence(
          elapsedSilence: const Duration(seconds: 4),
          firstTurn: true,
          soften1Used: false,
          soften2Used: false,
        ),
        SilenceDecision.keepListening,
      );
      expect(
        decideSilence(
          elapsedSilence: silenceSoften1FirstTurn,
          firstTurn: true,
          soften1Used: false,
          soften2Used: false,
        ),
        SilenceDecision.softenPrompt1,
      );
    });

    test('soften1 이미 사용됐으면 soften2 임계까지 keepListening', () {
      expect(
        decideSilence(
          elapsedSilence: const Duration(seconds: 5),
          firstTurn: false,
          soften1Used: true,
          soften2Used: false,
        ),
        SilenceDecision.keepListening,
      );
    });

    test('soften2 도달 & 미사용이면 softenPrompt2', () {
      expect(
        decideSilence(
          elapsedSilence: silenceSoften2,
          firstTurn: false,
          soften1Used: true,
          soften2Used: false,
        ),
        SilenceDecision.softenPrompt2,
      );
    });

    test('endProposal 도달이면 proposeEnd (soften 사용 무관)', () {
      expect(
        decideSilence(
          elapsedSilence: silenceEndProposal,
          firstTurn: false,
          soften1Used: true,
          soften2Used: true,
        ),
        SilenceDecision.proposeEnd,
      );
    });
  });
}
