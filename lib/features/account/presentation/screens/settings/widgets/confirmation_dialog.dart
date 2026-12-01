import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../../../../../../core/widgets/bl/bl_button.dart';

/// White confirmation panel used by the Settings overlays.
///
/// The left action is outlined and the right action is solid, exactly as
/// shown in the designs. Both callbacks are optional UI-only hooks.
class SettingsConfirmationDialog extends StatelessWidget {
  const SettingsConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.leftLabel,
    this.rightLabel,
    this.onLeft,
    this.onRight,
    this.titleStyle,
  });

  final String title;
  final String message;
  final String leftLabel;

  /// When null the dialog shows a single full-width primary action
  /// ([leftLabel]) — used for informational notices.
  final String? rightLabel;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              style: titleStyle ??
                  tt.titleMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: c.inkMuted),
            ),
            const SizedBox(height: 20),
            if (rightLabel == null)
              BlButton(
                label: leftLabel,
                expanded: true,
                onPressed: onLeft,
              )
            else
              Row(
                children: <Widget>[
                  Expanded(
                    child: BlButton(
                      label: leftLabel,
                      variant: BlButtonVariant.secondary,
                      expanded: true,
                      onPressed: onLeft,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: BlButton(
                      label: rightLabel!,
                      expanded: true,
                      onPressed: onRight,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
