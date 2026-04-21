// lib/features/call/call_screen.dart
//
// 통화 화면. CallState 패턴매칭으로 오브/캡션/상태 텍스트만 렌더한다.
// 모든 전이는 CallController가 단일 진실 원천.
// 라이프사이클(backgrounded/foregrounded)은 이 State의 WidgetsBindingObserver mixin이 디스패치.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/router.dart';
import '../../core/ux/coachmark.dart';
import '../../core/ux/semantics_announcer.dart';
import 'call_event.dart';
import 'call_state.dart';
import 'widgets/captions.dart';
import 'widgets/countdown_orb.dart';
import 'widgets/end_button.dart';
import 'widgets/end_confirm_sheet.dart';
import 'widgets/interruption_dialog.dart';
import 'widgets/status_label.dart';
import 'widgets/wave_orb.dart';

class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key});
  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen>
    with WidgetsBindingObserver {
  final _announcer = SemanticsAnnouncer();
  bool _sheetOpen = false;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(callControllerProvider.notifier).handle(const StartCall());
      maybeShowCoachmark(
        context: context,
        prefs: ref.read(metaPrefsProvider),
        key: 'call_first',
        message: AppLocalizations.of(context).callCoachmark,
      );
    });
  }

  @override
  void dispose() {
    _sheetOpen = false;
    _dialogOpen = false;
    WidgetsBinding.instance.removeObserver(this);
    _announcer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final c = ref.read(callControllerProvider.notifier);
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(c.handle(const Foregrounded()));
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        unawaited(c.handle(const Backgrounded()));
      case AppLifecycleState.detached:
        unawaited(c.handle(const UserDiscard()));
    }
  }

  // MVP reuses EndConfirmSheet for both user-tap and silence-triggered ConfirmingEnd.
  // The fork to SilenceEndSheet is deferred to Phase 4 (UI_GUIDE §14.6 vs §14.5 differ in copy + button styling).
  Future<void> _handleConfirmingEnd() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    final result = await showEndConfirmSheet(context);
    _sheetOpen = false;
    if (!mounted) return;
    final c = ref.read(callControllerProvider.notifier);
    switch (result) {
      case EndConfirmResult.continueCall:
      case null: // barrier dismiss = continue
        await c.handle(const UserContinue());
      case EndConfirmResult.stop:
        await c.handle(const UserConfirmEnd());
    }
  }

  Future<void> _handlePaused(Paused state) async {
    if (_dialogOpen || _sheetOpen) return; // don't stack on top of existing modal
    if (state.reason == PauseReason.crisis) return; // crisis: no dialog
    _dialogOpen = true;
    final choice = await showInterruptionDialog(context);
    _dialogOpen = false;
    if (!mounted) return;
    final c = ref.read(callControllerProvider.notifier);
    switch (choice) {
      case InterruptionChoice.resume:
      case null:
        await c.handle(const UserContinue());
      case InterruptionChoice.saveSoFar:
        await c.handle(const UserConfirmEnd());
      case InterruptionChoice.discard:
        await c.handle(const UserDiscard());
    }
  }

  void _onStateChange(CallState? prev, CallState next) {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    final msg = switch (next) {
      Starting() => l.a11yAnnounceStarting,
      AiSpeaking() => l.a11yAnnounceAiSpeaking,
      Listening() => l.a11yAnnounceListening,
      Thinking() => l.a11yAnnounceThinking,
      Paused() => l.a11yAnnouncePaused,
      ConfirmingEnd() => l.a11yAnnounceConfirmingEnd,
      Summarizing() => l.a11yAnnounceSummarizing,
      _ => null,
    };
    if (msg != null) _announcer.announce(context, msg);

    if (next is ConfirmingEnd) unawaited(_handleConfirmingEnd());
    if (next is Paused) unawaited(_handlePaused(next));
    if (next is Done) {
      if (_sheetOpen || _dialogOpen) {
        Navigator.of(context).pop();
      }
      final draft = next.draft;
      Future.microtask(() {
        if (!mounted) return;
        unawaited(Navigator.of(context).pushReplacementNamed(
          AppRoutes.summary,
          arguments: draft,
        ));
      });
    }
    if (next is Fatal) {
      if (_sheetOpen || _dialogOpen) {
        Navigator.of(context).pop();
      }
      Future.microtask(() {
        if (!mounted) return;
        unawaited(
          Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CallState>(callControllerProvider, _onStateChange);
    final state = ref.watch(callControllerProvider);

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: Center(child: _ElapsedLabel(state: state)),
              ),
              Center(
                child: _CenterStage(
                  state: state,
                  onCancel: () => ref
                      .read(callControllerProvider.notifier)
                      .handle(const UserCancelStarting()),
                ),
              ),
              Positioned(
                bottom: 70,
                left: 0,
                right: 0,
                child: Center(
                  child: EndButton(
                    onTap: () async {
                      await ref
                          .read(callControllerProvider.notifier)
                          .handle(const UserEnd());
                    },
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

class _CenterStage extends StatelessWidget {
  const _CenterStage({required this.state, required this.onCancel});
  final CallState state;
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) {
    if (state is Starting) {
      final s = state as Starting;
      return CountdownOrb(
        value: s.countdown,
        onCancel: onCancel,
      );
    }
    final mode = switch (state) {
      AiSpeaking() => OrbMode.aiSpeaking,
      Listening() || Transcribing() => OrbMode.listening,
      Thinking() => OrbMode.thinking,
      Paused() => OrbMode.paused,
      Fatal() => OrbMode.error,
      _ => OrbMode.listening,
    };
    final caption = switch (state) {
      Transcribing(:final partial) => partial,
      _ => '',
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WaveOrb(mode: mode, statusText: statusLabelFor(context, state)),
        const SizedBox(height: 24),
        Captions(text: caption),
      ],
    );
  }
}

class _ElapsedLabel extends StatelessWidget {
  const _ElapsedLabel({required this.state});
  final CallState state;
  @override
  Widget build(BuildContext context) {
    final d = state.elapsed;
    final mm = d.inMinutes.toString().padLeft(2, '0');
    final ss = (d.inSeconds % 60).toString().padLeft(2, '0');
    return Text('$mm:$ss',
        style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 14));
  }
}
