// 회고 상세. 요약 + 키워드 + (토글) 원문 버블 + 삭제.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/di.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/ux/haptics.dart';
import '../../data/models/retrospect.dart';

class DetailScreen extends ConsumerStatefulWidget {
  const DetailScreen({super.key, required this.retrospectId});
  final String retrospectId;
  @override
  ConsumerState<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends ConsumerState<DetailScreen> {
  bool _expanded = false;
  Future<Retrospect?>? _fut;

  @override
  void initState() {
    super.initState();
    _fut = ref.read(retrospectRepositoryProvider).getById(widget.retrospectId);
  }

  Future<void> _confirmDelete() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.detailDeleteDialogTitle),
        content: Text(l.detailDeleteDialogBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l.detailDeleteCancel)),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l.detailDeleteConfirm)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final deletedMsg = l.detailDeletedToast;
    await Haptics.destructive();
    await ref.read(retrospectRepositoryProvider).delete(widget.retrospectId);
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(SnackBar(content: Text(deletedMsg)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: Color(0xFFA1A1AA)),
            onSelected: (v) {
              if (v == 'delete') _confirmDelete();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'delete', child: Text(l.detailDeleteMenu)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<Retrospect?>(
          future: _fut,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final r = snap.data;
            if (r == null) {
              return Center(child: Text(l.homeError));
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                if (r.mood.isNotEmpty)
                  Center(
                      child: Text(r.mood,
                          style: const TextStyle(fontSize: 48))),
                const SizedBox(height: 8),
                Text(r.summary,
                    style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: r.keywords
                      .map((k) => Text('#$k',
                          style: const TextStyle(
                              color: Color(0xFF7FFFD4),
                              fontSize: 12,
                              fontWeight: FontWeight.w500)))
                      .toList(),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_expanded
                          ? l.detailRawToggleHide
                          : l.detailRawToggleShow),
                      const SizedBox(width: 4),
                      Icon(_expanded
                          ? PhosphorIconsRegular.caretUp
                          : PhosphorIconsRegular.caretDown),
                    ],
                  ),
                ),
                if (_expanded)
                  ...r.turns.map(
                    (t) => Align(
                      alignment: t.speaker == 'user'
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: t.speaker == 'user'
                              ? Colors.transparent
                              : const Color(0xFF1A1A1D),
                          border: t.speaker == 'user'
                              ? Border.all(
                                  color: const Color(0xFF7FFFD4), width: 1.5)
                              : null,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(t.text),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
