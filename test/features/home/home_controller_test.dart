import 'package:flutter_test/flutter_test.dart';

import 'package:ask_me_today/features/home/home_controller.dart';
import 'package:ask_me_today/features/call/openers.dart';

void main() {
  group('headerSlot 결정', () {
    test('22:30 → night', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 22, 30),
        lastRetrospectAt: DateTime(2026, 4, 20, 9),
      );
      expect(slot, TimeSlot.night);
    });
    test('gap 4일 → returning3d (시간대보다 우선)', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 9),
        lastRetrospectAt: DateTime(2026, 4, 16, 9),
      );
      expect(slot, TimeSlot.returning3d);
    });
    test('gap 8일 → returning7d (3d보다 우선)', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 9),
        lastRetrospectAt: DateTime(2026, 4, 12, 9),
      );
      expect(slot, TimeSlot.returning7d);
    });
    test('회고 0건 → 시간대만 반영', () {
      final slot = headerSlotFor(
        now: DateTime(2026, 4, 20, 7),
        lastRetrospectAt: null,
      );
      expect(slot, TimeSlot.morning);
    });
  });
}
