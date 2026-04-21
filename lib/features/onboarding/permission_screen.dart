// 권한 안내. 미허용/거부 시 "허용하기"로 OS 다이얼로그 트리거,
// permanentlyDenied면 설정 딥링크. 허용 후 HomeScreen으로 교체.
// HomeScreen을 직접 임포트하지 않고 AppRoutes.home 명명 라우트를 사용한다.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router.dart';
import '../../services/permission_service.dart';

class PermissionScreen extends ConsumerStatefulWidget {
  const PermissionScreen({super.key});
  @override
  ConsumerState<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends ConsumerState<PermissionScreen> {
  bool _busy = false;
  bool _permanentlyDenied = false;

  Future<void> _request() async {
    setState(() => _busy = true);
    final svc = ref.read(permissionServiceProvider);
    final navigator = Navigator.of(context); // capture before awaits
    final mic = await svc.request(AppPermission.microphone);
    final speech = await svc.request(AppPermission.speechRecognition);
    final granted =
        mic == PermissionStatus.granted && speech == PermissionStatus.granted;
    final permDenied = mic == PermissionStatus.permanentlyDenied ||
        speech == PermissionStatus.permanentlyDenied;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _permanentlyDenied = permDenied;
    });
    if (granted) {
      unawaited(navigator.pushReplacementNamed(AppRoutes.home));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 80),
              Text(l.permissionTitle, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 12),
              Text(
                _permanentlyDenied ? l.permissionRevisitBody : l.permissionBody,
                style: theme.textTheme.bodyMedium,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : (_permanentlyDenied
                          ? () {
                              ref
                                  .read(permissionServiceProvider)
                                  .openAppSettings();
                            }
                          : _request),
                  child: Text(
                    _permanentlyDenied
                        ? l.permissionOpenSettings
                        : l.permissionAllow,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
