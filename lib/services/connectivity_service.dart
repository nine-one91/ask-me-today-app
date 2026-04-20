// 네트워크 온오프라인 감지 서비스. Phase 2c에서 connectivity_plus 어댑터.

abstract class ConnectivityService {
  Stream<bool> get isOnline;
  Future<bool> currentlyOnline();
}
