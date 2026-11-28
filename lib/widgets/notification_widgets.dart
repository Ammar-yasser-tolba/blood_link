import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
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
    return Semantics(
      label: semanticLabel,
      child: Container(
        width: AppSizes.notificationBadgeSize,
        height: AppSizes.notificationBadgeSize,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Center(
          child: Icon(
            icon,
            color: Colors.white,
            size: AppSizes.notificationBadgeIconSize,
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
    return Text(label, style: AppTextStyles.notificationSection);
  }
}

/// One tappable notification row. Styling only; [onTap] and [onLinkTap] stay
/// empty until the backend/navigation task wires them.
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
    return Semantics(
      button: true,
      label: '$title notification',
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NotificationBadge(
                  icon: icon,
                  color: badgeColor,
                  semanticLabel: badgeLabel,
                ),
                const SizedBox(width: AppSizes.notificationTextGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(t(context, title), style: AppTextStyles.notificationTitle),
                      const SizedBox(height: AppSizes.notificationTitleSubtitleGap),
                      Text(subtitle, style: AppTextStyles.notificationSubtitle),
                      if (linkLabel != null) ...[
                        const SizedBox(height: AppSizes.notificationLinkTopGap),
                        _InlineLink(
                          label: linkLabel!,
                          onTap: onLinkTap ?? () {},
                        ),
                        const SizedBox(height: AppSizes.notificationLinkTimeGap),
                      ] else
                        const SizedBox(
                          height: AppSizes.notificationSubtitleTimeGap,
                        ),
                      Text(time, style: AppTextStyles.notificationTime),
                    ],
                  ),
                ),
              ],
            ),
            if (showDivider)
              const SizedBox(height: AppSizes.notificationRowDividerGap),
            if (showDivider)
              const Divider(
                height: AppSizes.notificationDividerHeight,
                color: AppColors.fieldBorder,
              ),
          ],
        ),
      ),
    );
  }
}

/// Inline link with a 48 px invisible tap area layered over the exact text
/// position, so the layout stays identical to the design.
class _InlineLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _InlineLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 17,
      child: Stack(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(label, style: AppTextStyles.notificationSubtitle),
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
