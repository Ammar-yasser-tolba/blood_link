import 'package:flutter/material.dart';

import '../../core/theme/bl_colors.dart';
import '../../core/theme/bl_theme.dart';

/// Button visual variants from the design system.
enum BlButtonVariant {
  /// Crimson fill, white label — the main CTA.
  primary,

  /// Surface fill, oxblood label and border — secondary actions.
  secondary,

  /// Oxblood fill, white label — strong secondary ("Join us").
  dark,

  /// Blush fill, crimson label — soft/destructive actions ("Delete request").
  soft,
}

/// Themed button used across the redesign. Sizes to its content; pass
/// [expanded] for full-width CTAs. [loading] shows a spinner and blocks taps.
class BlButton extends StatelessWidget {
  const BlButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = BlButtonVariant.primary,
    this.expanded = false,
    this.loading = false,
    this.height = 48,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final BlButtonVariant variant;
  final bool expanded;
  final bool loading;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final Color bg;
    final Color fg;
    final BorderSide? side;
    switch (variant) {
      case BlButtonVariant.primary:
        bg = c.crimson;
        fg = c.onPrimary;
        side = null;
      case BlButtonVariant.secondary:
        bg = c.surface;
        fg = c.oxblood;
        side = BorderSide(color: c.oxblood);
      case BlButtonVariant.dark:
        bg = c.oxblood;
        fg = c.onPrimary;
        side = null;
      case BlButtonVariant.soft:
        bg = c.badgeInfoBg;
        fg = c.crimson;
        side = null;
    }

    final bool enabled = onPressed != null && !loading;
    final Widget child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: enabled ? fg : fg.withValues(alpha: 0.6),
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 18, color: enabled ? fg : fg.withValues(alpha: 0.6)),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.labelLarge?.copyWith(
                    color: enabled ? fg : fg.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          );

    final Widget button = Material(
      color: enabled ? bg : bg.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusButton),
        side: side ?? BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );

    if (expanded) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
