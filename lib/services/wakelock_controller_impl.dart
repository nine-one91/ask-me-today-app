// wakelock_plus 기반 WakelockController 구현.

import 'package:wakelock_plus/wakelock_plus.dart';

import 'wakelock_controller.dart';

class WakelockPlusController implements WakelockController {
  @override
  Future<void> enable() => WakelockPlus.enable();

  @override
  Future<void> disable() => WakelockPlus.disable();
}
