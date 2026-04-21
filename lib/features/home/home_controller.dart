// 홈 화면 부수 상태(헤더 슬롯·오프라인) 산출.
// 회고 리스트 자체는 retrospectsProvider(StreamProvider)로 직접 구독한다.

import '../call/openers.dart';

TimeSlot headerSlotFor({
  required DateTime now,
  required DateTime? lastRetrospectAt,
}) {
  final gap = lastRetrospectAt == null
      ? null
      : now.difference(lastRetrospectAt);
  return slotOf(now, gapSinceLast: gap);
}
