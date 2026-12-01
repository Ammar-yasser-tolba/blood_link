import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../requests/data/models/pledge_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../../requests/data/services/pledge_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../requests/domain/widgets/donation_quiz_dialog.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_chips.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/empty_state_view.dart';
import '../../../account/presentation/widgets/user_avatar.dart';
import '../../../account/presentation/screens/settings/widgets/confirmation_dialog.dart';
import '../../../requests/presentation/screens/create_request.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';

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
    // Synchronous re-entry guard — the button only disables after the
    // setState rebuild; a fast double-tap would run pledge/cancel twice.
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final String? requestId = request.id;
      bool ok;
      if (pledged) {
        // Same confirmation Post Details uses — one accidental tap must
        // not permanently remove the pledge and decrement pledgedUnits.
        final bool? confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) =>
              SettingsConfirmationDialog(
            title: t(dialogContext, 'Cancel pledge'),
            message: t(dialogContext,
                'Cancel your pledge to donate? The requester will see the update.'),
            leftLabel: t(dialogContext, 'Back'),
            rightLabel: t(dialogContext, 'Cancel pledge'),
            onLeft: () => Navigator.of(dialogContext).pop(false),
            onRight: () => Navigator.of(dialogContext).pop(true),
          ),
        );
        if (confirm != true || !mounted) return;
        ok = await PledgeService.cancelPledge(requestId ?? '');
      } else {
        // null = quiz cancelled/not eligible — silent, no error snackbar.
        final bool? pledgedOk = await _pledge(request);
        if (pledgedOk == null) return;
        ok = pledgedOk;
      }
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(context, 'Could not save the pledge. Try again.')),
        ));
      }
    } finally {
      // _busy must reset on EVERY path — an unexpected throw (dialog,
      // prefs write) used to leave the button stuck on "...".
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Campaign pledges go through the SAME pre-donation quiz + owner
  /// notification flow as Post Details — a direct PledgeService.pledge
  /// call here used to bypass both (and stored base64 avatarUrls).
  Future<bool?> _pledge(BloodRequestModel request) async {
    final String? requestId = request.id;
    final String? ownerId = request.ownerId;
    final String? myUid = FirebaseAuth.instance.currentUser?.uid;
    if (requestId == null ||
        requestId.isEmpty ||
        ownerId == null ||
        ownerId.isEmpty ||
        myUid == null) {
      return false;
    }
    if (!request.isOpen || request.isExpired) return null;
    final UserProvider userProvider = context.read<UserProvider>();
    final String quizKey = 'quiz_passed_${myUid}_$requestId';
    Map<String, String>? quiz = _loadPassedQuiz(quizKey);
    if (quiz == null) {
      quiz = await DonationQuizDialog.show(
          context, age: userProvider.user.age);
      if (!mounted || quiz == null) return null;
      if (!DonationQuizDialog.isPassed(quiz)) {
        await showDialog<void>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            backgroundColor: context.bl.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BlTheme.radiusCard),
            ),
            title: Text(
              t(dialogContext, 'Not eligible right now'),
              style: Theme.of(dialogContext)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: context.bl.ink),
            ),
            content: Text(
              t(dialogContext,
                  'Based on your answers, you may not be eligible to donate at this time. Please consult a doctor before donating — your safety comes first.'),
              style: Theme.of(dialogContext)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.bl.inkMuted),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(t(dialogContext, 'OK')),
              ),
            ],
          ),
        );
        return null;
      }
      AppPrefs.setRawString(quizKey, jsonEncode(quiz));
    }
    final String myName = userProvider.user.name;
    final String displayName =
        myName.trim().isEmpty ? 'Someone' : myName.trim();
    final ({bool success, bool created}) pledged =
        await PledgeService.pledge(
      request: request,
      name: displayName,
      quizAnswers: quiz,
      // avatarUrl intentionally omitted (same as Post Details): pledges
      // render via RemoteUserAvatar, so base64 avatars never land in
      // pledge documents.
    );
    if (!pledged.success || !mounted) return pledged.success;
    // Only a genuinely NEW pledge notifies the owner.
    if (pledged.created) {
      unawaited(NotificationService.notify(
        userId: ownerId,
        type: 'donate-offer',
        title: 'Donation offer',
        body:
            '$displayName pledged to donate for your request "${request.title}".',
        senderId: myUid,
        senderName: displayName,
        requestId: requestId,
      ));
    }
    return true;
  }

  /// Stored passing quiz answers for a (user, request) pair, or null —
  /// mirrors Post Details' T3.3 helper.
  Map<String, String>? _loadPassedQuiz(String key) {
    final String? raw = AppPrefs.rawString(key);
    if (raw == null) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return decoded.map(
          (Object? k, Object? v) => MapEntry('$k', '$v'));
    } catch (_) {
      return null;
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
