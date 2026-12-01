import 'package:flutter/material.dart';

import '../../../../core/constants/blood_groups.dart';
import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/services/watch_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';

/// Saved searches / watchlist (F8): the user saves a blood group +
/// governorate (+ optional urgent-only) and gets an in-app notification
/// whenever a matching request is created.
class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  /// Bumped on retry — a new key makes the StreamBuilder resubscribe.
  int _retryKey = 0;

  /// Stable stream (perf round).
  late final _watchesStream = WatchService.myWatchesStream();

  /// Watch ids with a delete in flight — prevents a double-tap from
  /// firing two deletes (the second would fail and show a bogus error
  /// snackbar after the first already succeeded).
  final Set<String> _deleting = <String>{};

  Future<void> _addWatch(BuildContext context) async {
    String? bloodGroup;
    String? governorate;
    bool urgentOnly = false;
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setD) {
          final BlColors c = context.bl;
          final TextTheme tt = Theme.of(context).textTheme;
          return AlertDialog(
            backgroundColor: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BlTheme.radiusCard),
            ),
            title: Text(
              t(dialogContext, 'New saved search'),
              style: tt.titleMedium?.copyWith(color: c.ink),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BlDropdownField<String>(
                    label: t(dialogContext, 'Blood group'),
                    hint: t(dialogContext, 'Any'),
                    items: const <String>['Any', ...bloodGroups],
                    value: bloodGroup ?? 'Any',
                    onChanged: (String? v) =>
                        setD(() => bloodGroup =
                            v == null || v == 'Any' ? null : v),
                  ),
                  const SizedBox(height: 12),
                  BlDropdownField<String>(
                    label: t(dialogContext, 'Governorate'),
                    hint: t(dialogContext, 'Any'),
                    items:
                        const <String>['Any', ...profileGovernorates],
                    value: governorate ?? 'Any',
                    onChanged: (String? v) =>
                        setD(() => governorate =
                            v == null || v == 'Any' ? null : v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      t(dialogContext, 'Urgent requests only'),
                      style: tt.bodyMedium?.copyWith(color: c.ink),
                    ),
                    value: urgentOnly,
                    activeThumbColor: c.crimson,
                    onChanged: (bool v) => setD(() => urgentOnly = v),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(false),
                child: Text(t(dialogContext, 'Cancel')),
              ),
              TextButton(
                // A watch with no filters matches EVERY request —
                // notification spam. Require at least one criterion.
                onPressed: (bloodGroup == null &&
                        governorate == null &&
                        !urgentOnly)
                    ? null
                    : () => Navigator.of(dialogContext).pop(true),
                child: Text(t(dialogContext, 'Save')),
              ),
            ],
          );
        },
      ),
    );
    if (saved != true || !context.mounted) return;
    final bool ok = await WatchService.addWatch(
      bloodGroup: bloodGroup,
      governorate: governorate,
      urgentOnly: urgentOnly,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? t(context, 'Saved search added')
          : t(context, 'Could not save the search. Try again.')),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Saved searches')),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: BlButton(
                label: t(context, 'New saved search'),
                icon: Icons.add,
                variant: BlButtonVariant.secondary,
                onPressed: () => _addWatch(context),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<Watch>>(
                key: ValueKey<int>(_retryKey),
                stream: _watchesStream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () =>
                          setState(() => _retryKey++),
                      child: const SizedBox(height: 120),
                    );
                  }
                  if (!snap.hasData) {
                    return const ListStatusView(
                      loading: true,
                      child: SizedBox(height: 120),
                    );
                  }
                  final List<Watch> watches = snap.data!;
                  if (watches.isEmpty) {
                    return EmptyStateView(
                      message: t(context,
                          'No saved searches yet. Add one to get notified when matching requests appear.'),
                      actionLabel: t(context, 'New saved search'),
                      onAction: () => _addWatch(context),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: watches.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final Watch w = watches[i];
                      final List<String> parts = <String>[
                        if ((w.bloodGroup ?? '').isNotEmpty)
                          w.bloodGroup!,
                        if ((w.governorate ?? '').isNotEmpty)
                          w.governorate!,
                        if (w.urgentOnly) t(context, 'Urgent only'),
                      ];
                      return BlCard(
                        child: Row(
                          children: <Widget>[
                            Icon(Icons.bookmark_outline,
                                color: c.crimson, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    parts.join(' · '),
                                    style: tt.bodyLarge?.copyWith(
                                      color: c.ink,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (w.createdAt != null)
                                    Text(
                                      _fmtDate(w.createdAt!),
                                      style: tt.bodySmall
                                          ?.copyWith(color: c.hint),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline,
                                  size: 20, color: c.hint),
                              tooltip: t(context, 'Delete'),
                              onPressed: _deleting.contains(w.id)
                                  ? null
                                  : () async {
                                      if (_deleting.contains(w.id)) return;
                                      setState(() => _deleting.add(w.id));
                                      final bool ok =
                                          await WatchService.deleteWatch(w.id);
                                      if (!mounted || !context.mounted) {
                                        return;
                                      }
                                      setState(() => _deleting.remove(w.id));
                                      if (!ok) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(
                                          content: Text(t(context,
                                              'Could not delete. Please try again.')),
                                        ));
                                      }
                                    },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
