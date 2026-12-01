import 'package:flutter/material.dart';

/// Donor badge kinds. Level badges are earned automatically from the
/// completed-donation count; [verified] marks any donor with at least
/// one fulfilled donation; [topDonor] is the monthly leaderboard winner.
enum BadgeKind {
  firstDrop,
  lifesaver,
  guardian,
  legend,
  topDonor,
  verified,
  communityBuilder,
}

class BadgeSpec {
  const BadgeSpec({
    required this.kind,
    required this.minCount,
    required this.icon,
    required this.labelKey,
  });

  final BadgeKind kind;

  /// Completed donations needed (0 for non-count badges).
  final int minCount;
  final IconData icon;

  /// English key looked up through the localization helper.
  final String labelKey;
}

/// Pure badge logic — counts come from real data only:
///  - own profile: DonationService.donationsStream().length
///  - other users: donors/{id}.donationCount (stamped at fulfilment)
class BadgeService {
  BadgeService._();

  /// Ordered level badges: First Drop 1, Lifesaver 3, Guardian 5,
  /// Legend 10. [topDonor] appends the monthly Top Donor badge.
  static const List<BadgeSpec> levelBadges = <BadgeSpec>[
    BadgeSpec(
      kind: BadgeKind.firstDrop,
      minCount: 1,
      icon: Icons.water_drop_outlined,
      labelKey: 'First Drop',
    ),
    BadgeSpec(
      kind: BadgeKind.lifesaver,
      minCount: 3,
      icon: Icons.favorite_outline,
      labelKey: 'Lifesaver',
    ),
    BadgeSpec(
      kind: BadgeKind.guardian,
      minCount: 5,
      icon: Icons.shield_outlined,
      labelKey: 'Guardian',
    ),
    BadgeSpec(
      kind: BadgeKind.legend,
      minCount: 10,
      icon: Icons.workspace_premium_outlined,
      labelKey: 'Legend',
    ),
  ];

  static const BadgeSpec verifiedBadge = BadgeSpec(
    kind: BadgeKind.verified,
    minCount: 1,
    icon: Icons.verified_outlined,
    labelKey: 'Verified Donor',
  );

  static const BadgeSpec topDonorBadge = BadgeSpec(
    kind: BadgeKind.topDonor,
    minCount: 0,
    icon: Icons.emoji_events_outlined,
    labelKey: 'Top Donor',
  );

  /// Referral badge (F16): earned by the invited user and by anyone who
  /// has invited at least one member.
  static const BadgeSpec communityBuilderBadge = BadgeSpec(
    kind: BadgeKind.communityBuilder,
    minCount: 0,
    icon: Icons.group_add_outlined,
    labelKey: 'Community Builder',
  );

  /// All badges earned for [donationCount] completed donations.
  /// [topDonor] adds the monthly badge (set by the leaderboard feature).
  static List<BadgeSpec> badgesFor(
    int donationCount, {
    bool topDonor = false,
    bool communityBuilder = false,
  }) {
    return <BadgeSpec>[
      for (final BadgeSpec b in levelBadges)
        if (donationCount >= b.minCount) b,
      if (donationCount > 0) verifiedBadge,
      if (topDonor) topDonorBadge,
      if (communityBuilder) communityBuilderBadge,
    ];
  }

  /// Highest earned level badge, or null — used for compact card marks.
  static BadgeSpec? topLevelFor(int donationCount) {
    BadgeSpec? best;
    for (final BadgeSpec b in levelBadges) {
      if (donationCount >= b.minCount) best = b;
    }
    return best;
  }
}
