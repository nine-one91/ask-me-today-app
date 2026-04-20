import 'package:ask_me_today/app.dart';
import 'package:ask_me_today/core/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('boots and shows localized title', (tester) async {
    await tester.pumpWidget(const AskMeTodayApp());
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(Scaffold));
    final l = AppLocalizations.of(ctx);
    expect(find.text(l.appTitle), findsOneWidget);
  });
}
