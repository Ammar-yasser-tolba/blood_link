import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../l10n/app_strings.dart';

/// Colored circular notification badge with a white built-in icon.
class NotificationBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String semanticLabel;

  const NotificationBadge({
    super.key,
    required this.icon,
    required this.color,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Semantics(
      label: semanticLabel,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Center(
          child: Icon(
            icon,
            color: c.onPrimary,
            size: 18,
          ),
        ),
      ),
    );
  }
}

/// `Today` / `Yesterday` group label.
class NotificationSectionLabel extends StatelessWidget {
  final String label;

  const NotificationSectionLabel(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context)
          .textTheme
          .titleSmall
          ?.copyWith(
            color: context.bl.ink,
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

/// One tappable notification row.
class NotificationRow extends StatelessWidget {
  final IconData icon;
  final Color badgeColor;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String time;
  final String? linkLabel;
  final VoidCallback onTap;
  final VoidCallback? onLinkTap;
  final bool showDivider;

  const NotificationRow({
    super.key,
    required this.icon,
    required this.badgeColor,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.onTap,
    this.linkLabel,
    this.onLinkTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$title notification',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  NotificationBadge(
                    icon: icon,
                    color: badgeColor,
                    semanticLabel: badgeLabel,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          t(context, title),
                          style: tt.titleSmall?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: tt.bodySmall?.copyWith(color: c.inkMuted),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (linkLabel != null) ...<Widget>[
                          const SizedBox(height: 6),
                          _InlineLink(
                            label: linkLabel!,
                            onTap: onLinkTap ?? () {},
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          time,
                          style: tt.labelSmall?.copyWith(color: c.hint),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (showDivider)
              Container(height: 1, color: c.divider),
          ],
        ),
      ),
    );
  }
}

/// Inline link with a generous tap area layered over the exact text
/// position, so the layout stays identical to the design.
class _InlineLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _InlineLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return SizedBox(
      height: 17,
      child: Stack(
        children: <Widget>[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              label,
              style: tt.labelMedium?.copyWith(
                color: c.crimson,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Center(
            child: Semantics(
              button: true,
              label: label,
              child: SizedBox(
                width: 96,
                height: 48,
                child: InkWell(onTap: onTap),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
