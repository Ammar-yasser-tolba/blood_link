import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../requests/data/core/donor_model.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../requests/data/models/donation_record.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../community/domain/services/badge_service.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../requests/data/services/donation_service.dart';
import '../../../auth/presentation/providers/user_provider.dart';

/// Small pill showing one earned donor badge (icon + localized label).
class BadgeChip extends StatelessWidget {
  const BadgeChip({super.key, required this.badge});

  final BadgeSpec badge;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool gold = badge.kind == BadgeKind.topDonor;
    final Color bg = gold ? c.badgeInfoBg : c.badgeVerifiedBg;
    final Color fg = gold ? c.badgeInfoFg : c.badgeVerifiedFg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(BlTheme.radiusBadge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(badge.icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            t(context, badge.labelKey),
            style: tt.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact verified check shown next to a donor's name on cards.
class VerifiedMark extends StatelessWidget {
  const VerifiedMark({super.key});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Icon(Icons.verified, size: 16, color: c.badgeVerifiedFg);
  }
}

/// Resolves the completed-donation count used for badges:
///  - the signed-in user's OWN profile reads their private donation
///    records (the only place fulfilment records are readable);
///  - any OTHER user reads the public `donationCount` stamped on their
///    donors doc at fulfilment.
int _donationCountFor(BuildContext context, String? ownerId) {
  if (ownerId == null) return 0;
  // Legacy data can hold SEVERAL donors docs for one owner — the first
  // match used to win arbitrarily and undercounted. Take the max:
  // fulfilment stamps the same counter on whichever doc it resolved.
  int best = 0;
  for (final DonorModel d
      in context.watch<BloodDataProvider>().donors) {
    if (d.ownerId == ownerId && d.donationCount > best) {
      best = d.donationCount;
    }
  }
  return best;
}

/// Row of earned badges for a profile. Pass [isSelf] for the signed-in
/// user's own profile (reads private donation records); otherwise
/// [ownerId] is the viewed user's uid (reads the public donors counter).
class DonorBadgesRow extends StatefulWidget {
  const DonorBadgesRow({super.key, this.ownerId, this.isSelf = false});

  final String? ownerId;
  final bool isSelf;

  @override
  State<DonorBadgesRow> createState() => _DonorBadgesRowState();
}

class _DonorBadgesRowState extends State<DonorBadgesRow> {
  /// Stable stream (perf round): lazily created on first access, so it
  /// is only subscribed when [DonorBadgesRow.isSelf] is true.
  late final _donationsStream = DonationService.donationsStream();

  @override
  Widget build(BuildContext context) {
    if (widget.isSelf) {
      return StreamBuilder<List<DonationRecord>>(
        stream: _donationsStream,
        builder: (context, snap) {
          final int count = snap.data?.length ?? 0;
          // F16: Community Builder badge from the signed-in user's own
          // referral fields (private — not readable for other users).
          final u = context.watch<UserProvider>().user;
          final bool community =
              (u.referredByUid?.isNotEmpty ?? false) || u.invitedCount > 0;
          return _BadgesWrap(count: count, communityBuilder: community);
        },
      );
    }
    final int count = _donationCountFor(context, widget.ownerId);
    return _BadgesWrap(count: count);
  }
}

class _BadgesWrap extends StatelessWidget {
  const _BadgesWrap({required this.count, this.communityBuilder = false});

  final int count;
  final bool communityBuilder;

  @override
  Widget build(BuildContext context) {
    final List<BadgeSpec> badges =
        BadgeService.badgesFor(count, communityBuilder: communityBuilder);
    if (badges.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final BadgeSpec b in badges) BadgeChip(badge: b),
      ],
    );
  }
}
