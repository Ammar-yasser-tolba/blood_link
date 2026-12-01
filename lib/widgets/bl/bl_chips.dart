import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/bl_colors.dart';
import '../../core/theme/bl_theme.dart';
import '../../l10n/app_strings.dart';

/// Small rounded label chip (tags, cities, meta info).
class BlTagChip extends StatelessWidget {
  const BlTagChip({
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
    final Color bg = selected ? c.primarySoft : c.surface;
    final Color fg = selected ? c.primarySoftFg : c.inkMuted;

    final Widget chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(BlTheme.radiusChip),
        border: Border.all(color: selected ? c.crimson : c.fieldBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: tt.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (onTap == null) return chip;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(BlTheme.radiusChip),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: chip),
    );
  }
}

/// Request/donor status values shown by the design.
enum BlStatus { open, fulfilled, closed, expired }

/// Status chip: open / fulfilled / closed / expired.
class BlStatusChip extends StatelessWidget {
  const BlStatusChip({super.key, required this.status});

  final BlStatus status;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final Color bg;
    final Color fg;
    final String label;
    switch (status) {
      case BlStatus.open:
        bg = c.badgeOpenBg;
        fg = c.badgeOpenFg;
        label = t(context, 'Open');
      case BlStatus.fulfilled:
        bg = c.badgeVerifiedBg;
        fg = c.badgeVerifiedFg;
        label = t(context, 'Fulfilled');
      case BlStatus.closed:
        bg = c.badgeExpiredBg;
        fg = c.badgeExpiredFg;
        label = t(context, 'Closed');
      case BlStatus.expired:
        bg = c.badgeExpiredBg;
        fg = c.badgeExpiredFg;
        label = t(context, 'Expired');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(BlTheme.radiusBadge),
      ),
      child: Text(
        label,
        style: tt.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

/// Highlight badge kinds from the design system.
enum BlBadgeKind { urgent, verified, open, info, neutral }

/// Small filled badge (URGENT / VERIFIED / OPEN / custom label).
class BlBadge extends StatelessWidget {
  const BlBadge({super.key, required this.kind, this.label});

  final BlBadgeKind kind;

  /// Overrides the default localized label.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final Color bg;
    final Color fg;
    final String text;
    switch (kind) {
      case BlBadgeKind.urgent:
        bg = c.badgeUrgentBg;
        fg = c.badgeUrgentFg;
        text = label ?? t(context, 'URGENT');
      case BlBadgeKind.verified:
        bg = c.badgeVerifiedBg;
        fg = c.badgeVerifiedFg;
        text = label ?? t(context, 'VERIFIED');
      case BlBadgeKind.open:
        bg = c.badgeOpenBg;
        fg = c.badgeOpenFg;
        text = label ?? t(context, 'OPEN');
      case BlBadgeKind.info:
        bg = c.badgeInfoBg;
        fg = c.badgeInfoFg;
        text = label ?? '';
      case BlBadgeKind.neutral:
        bg = c.badgeExpiredBg;
        fg = c.badgeExpiredFg;
        text = label ?? '';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(BlTheme.radiusBadge),
      ),
      child: Text(
        text,
        style: tt.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          fontSize: 10,
        ),
      ),
    );
  }
}

/// F19: live countdown chip for urgent requests with a needed-by date.
/// Shows "Expires in 6h / 2 days" (localized), turns red inside the
/// last 24 hours, and shows "Expired" once the deadline has passed.
class UrgentCountdownChip extends StatefulWidget {
  const UrgentCountdownChip({super.key, required this.neededBy});

  final DateTime neededBy;

  @override
  State<UrgentCountdownChip> createState() => _UrgentCountdownChipState();
}

class _UrgentCountdownChipState extends State<UrgentCountdownChip> {
  /// The countdown used to compute `now()` once per build — it never
  /// ticked, so "Expires in 6h" stayed frozen and past deadlines kept
  /// showing until an unrelated rebuild.
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    // neededBy is stored at MIDNIGHT of the needed day — the deadline
    // is the END of that day (same semantics as BloodRequestModel
    // .isPastDue). Comparing against the raw timestamp used to show
    // "Expired" for the entire needed day.
    final DateTime deadline = DateTime(
        widget.neededBy.year, widget.neededBy.month, widget.neededBy.day + 1);
    final Duration left = deadline.difference(DateTime.now());
    final bool expired = left.isNegative;
    final bool critical = expired || left < const Duration(hours: 24);

    final String label;
    if (expired) {
      label = t(context, 'Expired');
    } else if (left.inDays >= 1) {
      label = '${t(context, 'Expires in')} ${left.inDays} ${t(context, left.inDays == 1 ? 'day' : 'days')}';
    } else if (left.inHours >= 1) {
      label = '${t(context, 'Expires in')} ${left.inHours} ${t(context, left.inHours == 1 ? 'hour' : 'hours')}';
    } else if (left < const Duration(minutes: 1)) {
      label = t(context, 'Expires soon');
    } else {
      label = '${t(context, 'Expires in')} ${left.inMinutes} ${t(context, left.inMinutes == 1 ? 'minute' : 'minutes')}';
    }

    final Color bg = critical ? c.badgeUrgentBg : c.badgeInfoBg;
    final Color fg = critical ? c.badgeUrgentFg : c.badgeInfoFg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(BlTheme.radiusBadge),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            expired ? Icons.event_busy : Icons.hourglass_top,
            size: 12,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            label,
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
