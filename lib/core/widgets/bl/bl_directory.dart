import 'package:flutter/material.dart';

import '../../theme/bl_colors.dart';
import '../../theme/bl_theme.dart';
import '../../utils/date_formatter.dart';
import '../../../l10n/app_strings.dart';
import '../../../features/requests/data/models/blood_request_model.dart';
import '../../../features/auth/presentation/models/user_model.dart';
import '../../../features/donors/presentation/widgets/blood_drop.dart';
import '../../../features/account/presentation/widgets/user_avatar.dart';
import 'bl_chips.dart';
import 'bl_top_bar.dart';

/// Compact list-screen header (design 15/19/25/52/54): back arrow, centered
/// title, user avatar with the unread-notification badge on the end edge.
class BlDirectoryHeader extends StatelessWidget {
  const BlDirectoryHeader({
    super.key,
    required this.title,
    this.user,
    this.badgeCount = 0,
    this.onBack,
    this.onAvatarTap,
    this.trailing,
    this.showBack = true,
  });

  final String title;
  final UserModel? user;
  final int badgeCount;
  final VoidCallback? onBack;
  final VoidCallback? onAvatarTap;
  final bool showBack;

  /// Optional widget after the avatar (rarely needed).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[
      ?trailing,
      if (user != null)
        _AvatarBadge(
          user: user!,
          badgeCount: badgeCount,
          onTap: onAvatarTap ?? () {},
        ),
    ];
    return BlTopBar(
      title: title,
      showBack: showBack,
      onBack: onBack,
      actions: actions.isEmpty ? null : actions,
    );
  }
}

class _AvatarBadge extends StatelessWidget {
  const _AvatarBadge({
    required this.user,
    required this.badgeCount,
    required this.onTap,
  });

  final UserModel user;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Semantics(
      button: true,
      label: t(context, 'Profile'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              UserAvatar(
                size: 36,
                avatarUrl: user.avatarUrl,
                avatarPath: user.avatarPath,
              ),
              if (badgeCount > 0)
                PositionedDirectional(
                  top: -4,
                  end: -4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    constraints:
                        const BoxConstraints(minWidth: 15, minHeight: 15),
                    decoration: BoxDecoration(
                      color: c.crimson,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      badgeCount > 9 ? '9+' : '$badgeCount',
                      style: TextStyle(
                        color: c.onPrimary,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        height: 1,
                      ),
                      textAlign: TextAlign.center,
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

/// Tappable filter pill used on list screens: "Cairo ▾", "A+ ▾",
/// "= Filters". Sits in the filter row under the header.
class BlFilterPill extends StatelessWidget {
  const BlFilterPill({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final Widget pill = Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? c.primarySoft : c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusChip),
        border: Border.all(color: selected ? c.crimson : c.fieldBorder),
      ),
      // Bounded max width: some callers (PopupMenuButton.child inside
      // an unbounded Row) hand this pill infinite width, where the
      // Flexible text below would throw a RenderFlex overflow.
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 16, color: selected ? c.crimson : c.hint),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                style: tt.labelMedium?.copyWith(
                  color: selected ? c.crimson : c.ink,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onTap != null) ...<Widget>[
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: selected ? c.crimson : c.hint,
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return pill;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(BlTheme.radiusChip),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: pill),
    );
  }
}

/// Relative time label for cards: "12 min ago", "2h ago", "Yesterday",
/// then the localized date. [fallback] is used when [date] is null.
String relativeTimeLabel(
  DateTime? date, {
  required String languageCode,
  required String minAgo,
  required String hAgo,
  required String yesterdayLabel,
  String? fallback,
}) {
  if (date == null) return fallback ?? '';
  final DateTime now = DateTime.now();
  final Duration diff = now.difference(date);
  // Future dates (clock skew / scheduled posts) are NOT "0 min ago" —
  // show the absolute date instead.
  if (diff.isNegative) return formatDateLocalized(date, languageCode);
  if (diff.inMinutes < 1) return minAgo;
  if (diff.inMinutes < 60) return '${diff.inMinutes} $minAgo';
  if (diff.inHours < 24) return '${diff.inHours} $hAgo';
  final DateTime yesterday = DateTime(now.year, now.month, now.day - 1);
  final DateTime day = DateTime(date.year, date.month, date.day);
  if (day == yesterday) return yesterdayLabel;
  return formatDateLocalized(date, languageCode);
}

/// Request card used by Blood Request / All Posts / Urgent / Tag results /
/// Search results (design 15/52/53/26/27): bold title + URGENT badge,
/// "hospital · city" meta, and a bottom row with needed units + relative
/// time. The blood-group drop sits on the end edge.
class BlRequestCard extends StatelessWidget {
  const BlRequestCard({
    super.key,
    required this.request,
    required this.languageCode,
    this.onTap,
  });

  final BloodRequestModel request;
  final String languageCode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final String meta = <String>[
      request.hospitalName ?? '',
      request.city ?? '',
    ].where((String s) => s.isNotEmpty).join(' · ');
    final String amount = request.amount?.trim() ?? '';
    final String time = relativeTimeLabel(
      request.createdAt ?? request.neededBy,
      languageCode: languageCode,
      minAgo: t(context, 'min ago'),
      hAgo: t(context, 'h ago'),
      yesterdayLabel: t(context, 'Yesterday'),
      fallback: request.dateLabel(languageCode) ?? '',
    );

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        side: BorderSide(color: c.fieldBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            request.title,
                            style: tt.titleSmall?.copyWith(
                              color: c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (request.isUrgent) ...<Widget>[
                          const SizedBox(width: 8),
                          _MiniBadge(
                            label: t(context, 'URGENT'),
                            bg: c.badgeUrgentBg,
                            fg: c.badgeUrgentFg,
                          ),
                        ],
                        if (request.isHospital) ...<Widget>[
                          const SizedBox(width: 6),
                          _MiniBadge(
                            label: t(context, 'HOSPITAL'),
                            bg: c.badgeVerifiedBg,
                            fg: c.badgeVerifiedFg,
                          ),
                        ],
                        // T11: open request past its needed-by date shows
                        // an Expired state until the owner acts.
                        if (request.isPastDue) ...<Widget>[
                          const SizedBox(width: 6),
                          _MiniBadge(
                            label: t(context, 'Expired'),
                            bg: c.badgeExpiredBg,
                            fg: c.badgeExpiredFg,
                          ),
                        ],
                        // F19: live countdown chip on urgent requests
                        // that carry a needed-by deadline.
                        if (request.isUrgent &&
                            request.neededBy != null) ...<Widget>[
                          const SizedBox(width: 6),
                          UrgentCountdownChip(
                              neededBy: request.neededBy!),
                        ],
                      ],
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        meta,
                        style: tt.bodySmall?.copyWith(color: c.hint),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        if (amount.isNotEmpty)
                          Text(
                            '$amount ${t(context, int.tryParse(amount) == 1 ? 'unit' : 'units')}',
                            style: tt.labelMedium?.copyWith(
                              color: c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (amount.isNotEmpty && time.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                            child: Text('·',
                                style: tt.bodySmall?.copyWith(color: c.hint)),
                          ),
                        if (time.isNotEmpty)
                          Expanded(
                            child: Text(
                              time,
                              style: tt.bodySmall?.copyWith(color: c.hint),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              BloodDrop(
                width: 22,
                height: 30,
                color: c.crimson,
                label: request.bloodType,
                labelStyle: tt.labelSmall?.copyWith(
                  color: c.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Donor card (design 19/25): name + "AVAILABLE NOW" badge, "city · phone"
/// meta, blood-group drop on the end edge.
class BlDonorCard extends StatelessWidget {
  const BlDonorCard({
    super.key,
    required this.name,
    required this.bloodGroup,
    this.city,
    this.phone,
    this.available = true,
    this.isFavourite = false,
    this.onFavouriteTap,
    this.lastDonationAt,
    this.ratingAvg,
    this.ratingCount = 0,
    this.onTap,
  });

  final String name;
  final String bloodGroup;
  final String? city;
  final String? phone;
  final bool available;

  /// Star state + handler; the star only renders when [onFavouriteTap]
  /// is provided (donor must have a stable ownerId).
  final bool isFavourite;
  final VoidCallback? onFavouriteTap;

  /// When the donor last completed a donation — shown as "X days ago".
  final DateTime? lastDonationAt;

  /// Aggregated requester rating (T2): shown as "★ 4.5 (3)" when
  /// [ratingCount] > 0.
  final double? ratingAvg;
  final int ratingCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final String meta = <String>[
      if ((city ?? '').isNotEmpty) city!,
      if ((phone ?? '').isNotEmpty) phone!,
      if (lastDonationAt != null)
        '${t(context, 'Last donation')}: ${_daysAgo(context, lastDonationAt!)}',
    ].join(' · ');

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        side: BorderSide(color: c.fieldBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            name,
                            style: tt.titleSmall?.copyWith(
                              color: c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (available) ...<Widget>[
                          const SizedBox(width: 8),
                          _MiniBadge(
                            label: t(context, 'AVAILABLE NOW').toUpperCase(),
                            bg: c.badgeOpenBg,
                            fg: c.badgeOpenFg,
                          ),
                        ],
                      ],
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        meta,
                        style: tt.bodySmall?.copyWith(color: c.hint),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (ratingCount > 0 && ratingAvg != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(Icons.star_rounded,
                              size: 14, color: c.amber),
                          const SizedBox(width: 3),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              '${ratingAvg!.toStringAsFixed(1)} ($ratingCount)',
                              style: tt.labelSmall?.copyWith(
                                color: c.inkMuted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (onFavouriteTap != null) ...<Widget>[
                const SizedBox(width: 4),
                Semantics(
                  button: true,
                  label: isFavourite
                      ? t(context, 'Remove from favourites')
                      : t(context, 'Add to favourites'),
                  child: InkWell(
                    onTap: onFavouriteTap,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        isFavourite
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 22,
                        color: isFavourite ? c.amber : c.hint,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              BloodDrop(
                width: 22,
                height: 30,
                color: c.crimson,
                label: bloodGroup,
                labelStyle: tt.labelSmall?.copyWith(
                  color: c.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _daysAgo(BuildContext context, DateTime at) {
    final int days = DateTime.now().difference(at).inDays;
    if (days <= 0) return t(context, 'today');
    return '$days ${t(context, days == 1 ? 'day ago' : 'days ago')}';
  }
}

/// Registered-user card (design 54): avatar, name, city and an
/// AVAILABLE badge when the user is an available donor, plus the group
/// initial on the end edge.
class BlUserCard extends StatelessWidget {
  const BlUserCard({super.key, required this.user, this.onTap});

  final UserModel user;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        side: BorderSide(color: c.fieldBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              UserAvatar(
                size: 44,
                avatarUrl: user.avatarUrl,
                avatarPath: user.avatarPath,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            user.name,
                            style: tt.titleSmall?.copyWith(
                              color: c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (user.donateBloodEnabled == true) ...<Widget>[
                          const SizedBox(width: 8),
                          _MiniBadge(
                            label: t(context, 'AVAILABLE'),
                            bg: c.badgeOpenBg,
                            fg: c.badgeOpenFg,
                          ),
                        ],
                      ],
                    ),
                    if ((user.city ?? '').isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        user.city!,
                        style: tt.bodySmall?.copyWith(color: c.hint),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if ((user.bloodGroup ?? '').isNotEmpty)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    user.bloodGroup!,
                    style: tt.labelMedium?.copyWith(
                      color: c.crimson,
                      fontWeight: FontWeight.w800,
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

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(BlTheme.radiusBadge),
      ),
      child: Text(
        label,
        style: tt.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          fontSize: 10,
        ),
        maxLines: 1,
      ),
    );
  }
}
