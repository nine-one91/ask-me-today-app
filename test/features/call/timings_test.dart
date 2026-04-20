import 'package:ask_me_today/features/call/timings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('timings ordering', () {
    test('soften1 < soften1FirstTurn < soften2 < endProposal', () {
      expect(silenceSoften1 < silenceSoften1FirstTurn, true);
      expect(silenceSoften1FirstTurn < silenceSoften2, true);
      expect(silenceSoften2 < silenceEndProposal, true);
    });
    test('closingModeAt < hardWrapAt', () {
      expect(closingModeAt < hardWrapAt, true);
    });
    test('llmTimeout < summarizeTimeout', () {
      expect(llmTimeout < summarizeTimeout, true);
    });
    test('countdownDuration 정확히 1500ms', () {
      expect(countdownDuration, const Duration(milliseconds: 1500));
    });
  });
}
