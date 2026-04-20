// 시간대·되돌아오기 별 오프닝 질문 풀(PRD M05, ARCHITECTURE §24.4/§24.5).

import 'dart:math';

enum TimeSlot { morning, day, evening, night, returning3d, returning7d }

const Map<TimeSlot, List<String>> _pool = {
  TimeSlot.morning: [
    '오늘 시작은 어때?',
    '지금 어떤 기분으로 시작해?',
    '아침에 떠오른 생각 있어?',
  ],
  TimeSlot.day: [
    '오늘 지금까지 어땠어?',
    '지금 기분은 어때?',
    '점심 전후로 뭐가 있었어?',
  ],
  TimeSlot.evening: [
    '오늘 하루 어땠어?',
    '오늘 가장 마음에 남은 순간이 뭐야?',
    '오늘 제일 힘들었던 건 뭐였어?',
  ],
  TimeSlot.night: [
    '오늘도 수고했어. 하루가 어땠어?',
    '잠들기 전에 하고 싶은 얘기 있어?',
    '오늘 마음이 어디쯤 와 있어?',
  ],
  TimeSlot.returning3d: [
    '오랜만이다. 요즘 어때?',
    '며칠 만이네. 뭐 있었어?',
  ],
  TimeSlot.returning7d: [
    '다시 찾아줘서 고마워. 요즘 어떻게 지냈어?',
    '오래 못 봤네. 요새 어떤 시간을 보내?',
  ],
};

List<String> openersOf(TimeSlot slot) => _pool[slot] ?? const <String>[];

TimeSlot slotOf(DateTime now, {Duration? gapSinceLast}) {
  if (gapSinceLast != null && gapSinceLast.inDays >= 7) return TimeSlot.returning7d;
  if (gapSinceLast != null && gapSinceLast.inDays >= 3) return TimeSlot.returning3d;
  final h = now.hour;
  if (h >= 5 && h < 11) return TimeSlot.morning;
  if (h >= 11 && h < 18) return TimeSlot.day;
  if (h >= 18 && h < 22) return TimeSlot.evening;
  return TimeSlot.night;
}

String pickOpener({
  required TimeSlot slot,
  required String? lastOpener,
  int? seed,
}) {
  final pool = openersOf(slot);
  if (pool.isEmpty) return '오늘 하루 어땠어?';
  if (pool.length == 1) return pool.first;
  final rng = Random(seed);
  final candidates = pool.where((e) => e != lastOpener).toList();
  if (candidates.isEmpty) return pool[rng.nextInt(pool.length)];
  return candidates[rng.nextInt(candidates.length)];
}
