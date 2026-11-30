import 'package:flutter/material.dart';

import '../../core/theme/bl_colors.dart';
import '../../core/theme/bl_theme.dart';

/// In-app notification banner (e.g. "request fulfilled", "new message").
/// Slides in at the top of the screen; auto-dismiss is the caller's job.
class BlNoticeBanner extends StatelessWidget {
  const BlNoticeBanner({
    super.key,
    required this.message,
    this.icon = Icons.notifications_active_outlined,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.onClose,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Optional second action rendered next to [actionLabel] (e.g. a
  /// "Check again" next to "Resend").
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Material(
      color: c.surface,
      elevation: 4,
      shadowColor: c.shadow,
      borderRadius: BorderRadius.circular(BlTheme.radiusField),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
          border: Border.all(color: c.fieldBorder),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: c.crimson),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: tt.bodyMedium?.copyWith(color: c.ink),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              TextButton(
                onPressed: onAction,
                child: Text(
                  actionLabel!,
                  style: tt.labelMedium?.copyWith(color: c.crimson),
                ),
              ),
            ],
            if (secondaryActionLabel != null &&
                onSecondaryAction != null) ...<Widget>[
              TextButton(
                onPressed: onSecondaryAction,
                child: Text(
                  secondaryActionLabel!,
                  style: tt.labelMedium?.copyWith(color: c.crimson),
                ),
              ),
            ],
            if (onClose != null)
              InkWell(
                onTap: onClose,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 18, color: c.hint),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
