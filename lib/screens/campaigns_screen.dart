import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/bl_colors.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../models/pledge_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/blood_data_provider.dart';
import '../services/pledge_service.dart';
import '../widgets/bl/bl_button.dart';
import '../widgets/bl/bl_card.dart';
import '../widgets/bl/bl_chips.dart';
import '../widgets/bl/bl_top_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/user_avatar.dart';
import 'create_request.dart';
import 'post_details_screen.dart';

/// Progress ring shared by the campaign list and detail: pledged units
/// vs the campaign goal (both live Firestore counters).
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.value, required this.size});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final double clamped = value.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CircularProgressIndicator(
            value: clamped,
            strokeWidth: size * 0.09,
            backgroundColor: c.fieldBorder,
            valueColor: AlwaysStoppedAnimation<Color>(c.crimson),
          ),
          Text(
            '${(clamped * 100).round()}%',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

/// Campaigns are requests flagged `isCampaign` with a `campaignGoal`.
/// Pledging reuses the existing pledge system (requests/{id}/pledges).
class CampaignsScreen extends StatelessWidget {
  const CampaignsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final List<BloodRequestModel> campaigns = context
        .watch<BloodDataProvider>()
        .visibleRequests
        .where((BloodRequestModel r) => r.isCampaign)
        .toList(growable: false)
      ..sort((BloodRequestModel a, BloodRequestModel b) {
        // T10: urgent campaigns always lead the list.
        if (a.isUrgent != b.isUrgent) {
          return a.isUrgent ? -1 : 1;
        }
        final int goalA = _goalOf(a);
        final int goalB = _goalOf(b);
        final double pA = goalA <= 0 ? 0 : a.pledgedUnits / goalA;
        final double pB = goalB <= 0 ? 0 : b.pledgedUnits / goalB;
        final int cmp = pB.compareTo(pA);
        if (cmp != 0) return cmp;
        return (b.createdAt ?? DateTime(0))
            .compareTo(a.createdAt ?? DateTime(0));
      });

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Campaigns')),
            Expanded(
              child: campaigns.isEmpty
                  ? EmptyStateView(
                      message: t(
                        context,
                        'No campaigns yet. Create a request and enable campaign mode to start one.',
                      ),
                      actionLabel: t(context, 'Create Request'),
                      onAction: () => AppNavigator.push(
                        context,
                        const CreateRequestScreen(),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: campaigns.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final BloodRequestModel r = campaigns[i];
                        final int goal = CampaignsScreen._goalOf(r);
                        final double progress =
                            goal <= 0 ? 0 : r.pledgedUnits / goal;
                        return BlCard(
                          onTap: () => AppNavigator.push(
                            context,
                            CampaignDetailScreen(request: r),
                          ),
                          child: Row(
                            children: <Widget>[
                              _ProgressRing(value: progress, size: 56),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      r.title,
                                      style: tt.titleSmall?.copyWith(
                                        color: c.ink,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${r.bloodType} · ${r.hospitalName ?? ''} · ${r.city ?? ''}',
                                      style: tt.bodySmall
                                          ?.copyWith(color: c.hint),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${r.pledgedUnits}/${goal > 0 ? goal : CampaignsScreen._goalOf(r)} ${t(context, 'units pledged')}',
                                      style: tt.labelMedium?.copyWith(
                                        color: c.crimson,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              _statusChip(context, r),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static int _goalOf(BloodRequestModel r) =>
      r.campaignGoal ?? int.tryParse(r.amount ?? '') ?? 0;

  static Widget _statusChip(BuildContext context, BloodRequestModel r) {
    switch (r.status) {
      case 'fulfilled':
        return const BlStatusChip(status: BlStatus.fulfilled);
      case 'closed':
        return const BlStatusChip(status: BlStatus.closed);
      default:
        return const BlStatusChip(status: BlStatus.open);
    }
  }
}

/// Campaign detail: big progress ring, pledge/unpledge through the real
/// pledge service, and the live pledgers list with avatars.
class CampaignDetailScreen extends StatefulWidget {
  const CampaignDetailScreen({super.key, required this.request});

  final BloodRequestModel request;

  @override
  State<CampaignDetailScreen> createState() => _CampaignDetailScreenState();
}

class _CampaignDetailScreenState extends State<CampaignDetailScreen> {
  bool _busy = false;

  /// Stable streams (perf round): created once per request id so rebuilds
  /// never resubscribe. Null when the request has no Firestore id.
  late final String? _requestId = widget.request.id;
  late final Stream<PledgeModel?>? _myPledgeStream = _requestId == null
      ? null
      : PledgeService.myPledgeStream(_requestId);
  late final Stream<List<PledgeModel>>? _pledgesStream =
      _requestId == null ? null : PledgeService.pledgesStream(_requestId);

  Future<void> _togglePledge(BloodRequestModel request, bool pledged) async {
    setState(() => _busy = true);
    final String? requestId = request.id;
    bool ok;
    if (pledged) {
      ok = await PledgeService.cancelPledge(requestId ?? '');
    } else {
      ok = await PledgeService.pledge(
        request: request,
        name: context.read<UserProvider>().user.name,
        avatarUrl: context.read<UserProvider>().user.avatarUrl,
      );
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context, 'Could not save the pledge. Try again.')),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    // Live data: the ring, units and status come from the provider so
    // they update without reopening the screen.
    final BloodRequestModel r = context
            .watch<BloodDataProvider>()
            .requestById(_requestId) ??
        widget.request;
    final int goal = CampaignsScreen._goalOf(r);
    final double progress = goal <= 0 ? 0 : r.pledgedUnits / goal;
    final String? requestId = r.id;
    // Privacy: only the campaign OWNER may see who pledged — names,
    // avatars and pledge rows. Everyone else gets the count only.
    final bool isOwner = r.ownerId != null &&
        r.ownerId == FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: r.title),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: <Widget>[
                  BlCard(
                    child: Column(
                      children: <Widget>[
                        _ProgressRing(value: progress, size: 120),
                        const SizedBox(height: 14),
                        Text(
                          '${r.pledgedUnits} / ${goal > 0 ? goal : CampaignsScreen._goalOf(r)} ${t(context, 'units pledged')}',
                          style: tt.titleMedium?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${r.bloodType} · ${r.hospitalName ?? ''} · ${r.city ?? ''}',
                          style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (requestId != null && r.status == 'open' && !isOwner)
                    StreamBuilder<PledgeModel?>(
                      stream: _myPledgeStream,
                      builder: (context, snap) {
                        final bool pledged = snap.data != null;
                        return BlButton(
                          label: _busy
                              ? '...'
                              : pledged
                                  ? t(context, 'Cancel my pledge')
                                  : t(context, 'Pledge to donate'),
                          onPressed: _busy
                              ? null
                              : () => _togglePledge(r, pledged),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                  Text(
                    t(context, 'Pledgers').toUpperCase(),
                    style: tt.labelMedium?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (requestId == null)
                    EmptyStateView(message: t(context, 'Nothing here yet'))
                  else
                    StreamBuilder<List<PledgeModel>>(
                      stream: _pledgesStream,
                      builder: (context, snap) {
                        final List<PledgeModel> pledges =
                            snap.data ?? const <PledgeModel>[];
                        if (pledges.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: EmptyStateView(
                              message: t(context, 'No pledges yet'),
                            ),
                          );
                        }
                        if (!isOwner) {
                          // Non-owners: pledger COUNT only — never
                          // names or avatars.
                          return Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                '${pledges.length} ${t(context, 'people pledged to donate')}',
                                style: tt.bodyMedium
                                    ?.copyWith(color: c.inkMuted),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        }
                        return Column(
                          children: <Widget>[
                            for (final p in pledges)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: BlCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      UserAvatar(
                                        size: 40,
                                        avatarUrl: p.avatarUrl,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          p.name.isNotEmpty
                                              ? p.name
                                              : t(context, 'Deleted user'),
                                          style: tt.bodyLarge?.copyWith(
                                            color: c.ink,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (p.createdAt != null)
                                        Text(
                                          _fmtDate(p.createdAt!),
                                          style: tt.bodySmall
                                              ?.copyWith(color: c.hint),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () => AppNavigator.push(
                        context,
                        PostDetailsScreen(request: r),
                      ),
                      child: Text(
                        t(context, 'Open full request details'),
                        style: tt.labelLarge?.copyWith(color: c.crimson),
                      ),
                    ),
                  ),
                ],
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
