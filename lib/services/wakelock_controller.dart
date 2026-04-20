// 통화 중 화면 슬립 방지. Phase 2c에서 wakelock_plus 어댑터로 구현.
// CallController는 Done/Fatal 진입 시 disable을 호출한다.

abstract class WakelockController {
  Future<void> enable();
  Future<void> disable();
}
