// 마이크·음성인식 권한 요청/상태 조회. Phase 2c에서 permission_handler 어댑터.

enum AppPermission { microphone, speechRecognition }

enum PermissionStatus { granted, denied, permanentlyDenied, restricted, limited }

abstract class PermissionService {
  Future<PermissionStatus> status(AppPermission p);
  Future<PermissionStatus> request(AppPermission p);
  Future<bool> openAppSettings();
}
