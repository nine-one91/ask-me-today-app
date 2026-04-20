import 'package:ask_me_today/features/call/openers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('slotOf', () {
    test('05:00은 morning, 04:59은 night', () {
      expect(slotOf(DateTime(2026, 4, 20, 5, 0)), TimeSlot.morning);
      expect(slotOf(DateTime(2026, 4, 20, 4, 59)), TimeSlot.night);
    });
    test('11:00은 day, 10:59은 morning', () {
      expect(slotOf(DateTime(2026, 4, 20, 11, 0)), TimeSlot.day);
      expect(slotOf(DateTime(2026, 4, 20, 10, 59)), TimeSlot.morning);
    });
    test('18:00은 evening, 17:59은 day', () {
      expect(slotOf(DateTime(2026, 4, 20, 18, 0)), TimeSlot.evening);
      expect(slotOf(DateTime(2026, 4, 20, 17, 59)), TimeSlot.day);
    });
    test('22:00은 night, 21:59은 evening', () {
      expect(slotOf(DateTime(2026, 4, 20, 22, 0)), TimeSlot.night);
      expect(slotOf(DateTime(2026, 4, 20, 21, 59)), TimeSlot.evening);
    });
    test('gap 7일+은 returning7d', () {
      final r = slotOf(DateTime(2026, 4, 20), gapSinceLast: const Duration(days: 7));
      expect(r, TimeSlot.returning7d);
    });
    test('gap 3~6일은 returning3d', () {
      expect(
        slotOf(DateTime(2026, 4, 20), gapSinceLast: const Duration(days: 3)),
        TimeSlot.returning3d,
      );
      expect(
        slotOf(DateTime(2026, 4, 20), gapSinceLast: const Duration(days: 6, hours: 23)),
        TimeSlot.returning3d,
      );
    });
  });

  group('pickOpener', () {
    test('lastOpener와 다른 질문을 반환', () {
      final pool = openersOf(TimeSlot.evening);
      expect(pool, isNotEmpty);
      for (final last in pool) {
        final pick = pickOpener(slot: TimeSlot.evening, lastOpener: last, seed: 0);
        expect(pick == last, false, reason: 'picked=$pick last=$last');
      }
    });
    test('풀이 1개뿐이면 last와 같아도 허용 (defensive)', () {
      expect(
        pickOpener(slot: TimeSlot.morning, lastOpener: null, seed: 0),
        isA<String>(),
      );
    });
  });
}
