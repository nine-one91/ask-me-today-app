// connectivity_plus 기반 네트워크 온라인/오프라인 감지 어댑터.

import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

import 'connectivity_service.dart';

class ConnectivityServiceImpl implements ConnectivityService {
  ConnectivityServiceImpl({Connectivity? conn})
      : _conn = conn ?? Connectivity();

  final Connectivity _conn;

  bool _hasNet(List<ConnectivityResult> rs) =>
      rs.any((r) => r != ConnectivityResult.none);

  @override
  Stream<bool> get isOnline async* {
    yield await currentlyOnline();
    await for (final rs in _conn.onConnectivityChanged) {
      yield _hasNet(rs);
    }
  }

  @override
  Future<bool> currentlyOnline() async {
    final rs = await _conn.checkConnectivity();
    return _hasNet(rs);
  }
}
