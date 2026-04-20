// permission_handler 기반 마이크/음성인식 권한 어댑터.

import 'package:permission_handler/permission_handler.dart' as ph;

import 'permission_service.dart';

class PermissionServiceImpl implements PermissionService {
  @override
  Future<PermissionStatus> status(AppPermission p) async {
    final s = await _handle(p).status;
    return _map(s);
  }

  @override
  Future<PermissionStatus> request(AppPermission p) async {
    final s = await _handle(p).request();
    return _map(s);
  }

  @override
  Future<bool> openAppSettings() => ph.openAppSettings();

  ph.Permission _handle(AppPermission p) => switch (p) {
        AppPermission.microphone => ph.Permission.microphone,
        AppPermission.speechRecognition => ph.Permission.speech,
      };

  PermissionStatus _map(ph.PermissionStatus s) => switch (s) {
        ph.PermissionStatus.granted => PermissionStatus.granted,
        ph.PermissionStatus.denied => PermissionStatus.denied,
        ph.PermissionStatus.permanentlyDenied =>
          PermissionStatus.permanentlyDenied,
        ph.PermissionStatus.restricted => PermissionStatus.restricted,
        ph.PermissionStatus.limited => PermissionStatus.limited,
        ph.PermissionStatus.provisional => PermissionStatus.granted,
      };
}
