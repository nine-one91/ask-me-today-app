import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:ask_me_today/features/call/call_state.dart';
import 'package:ask_me_today/features/call/widgets/status_label.dart';

Future<String> _label(WidgetTester tester, CallState state) async {
  String? label;
  await tester.pumpWidget(Localizations(
    locale: const Locale('ko'),
    delegates: AppLocalizations.localizationsDelegates,
    child: Builder(builder: (ctx) {
      label = statusLabelFor(ctx, state);
      return const SizedBox();
    }),
  ));
  await tester.pump();
  return label!;
}

void main() {
  testWidgets('AiSpeaking → "말하는 중"', (tester) async {
    expect(await _label(tester, const AiSpeaking(text: '')), '말하는 중');
  });
  testWidgets('Listening firstTurn=false silence=0 → "듣고 있어"', (tester) async {
    expect(
      await _label(tester, const Listening(firstTurn: false)),
      '듣고 있어',
    );
  });
  testWidgets('Listening firstTurn=true silence=0 → "편하게 말해"', (tester) async {
    expect(
      await _label(tester, const Listening(firstTurn: true)),
      '편하게 말해',
    );
  });
  testWidgets('Listening 4s+ → "편하게 말해, 기다릴게"', (tester) async {
    expect(
      await _label(tester, const Listening(firstTurn: false, silenceAccumMs: 5000)),
      '편하게 말해, 기다릴게',
    );
  });
  testWidgets('Listening 8s+ → "준비되면 얘기해줘"', (tester) async {
    expect(
      await _label(tester, const Listening(firstTurn: false, silenceAccumMs: 9000)),
      '준비되면 얘기해줘',
    );
  });
  testWidgets('Thinking retry=2 → "잠깐만…"', (tester) async {
    expect(await _label(tester, const Thinking(retryCount: 2)), '잠깐만…');
  });
  testWidgets('Paused crisis → "지금은 듣고 있을게"', (tester) async {
    expect(
      await _label(
        tester,
        const Paused(
          before: Listening(firstTurn: false),
          reason: PauseReason.crisis,
        ),
      ),
      '지금은 듣고 있을게',
    );
  });
}
