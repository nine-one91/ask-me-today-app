import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/core/ux/haptics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call);
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('ctaTap은 lightImpact 1회', () async {
    await Haptics.ctaTap();
    expect(calls.length, 1);
    expect(calls.first.arguments, 'HapticFeedbackType.lightImpact');
  });

  test('endTap은 mediumImpact 1회', () async {
    await Haptics.endTap();
    expect(calls.length, 1);
    expect(calls.first.arguments, 'HapticFeedbackType.mediumImpact');
  });
}
