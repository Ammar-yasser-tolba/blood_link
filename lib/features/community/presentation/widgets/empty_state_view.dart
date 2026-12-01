import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';

class EmptyStateView extends StatelessWidget {
  final String message;

  /// Optional first action (U6): a brand button under the message.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Optional second, quieter action (T14: beginner-guide entry).
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  const EmptyStateView({
    super.key,
    this.message = 'Sorry nothing found',
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/Icons/no_result_found.png',
              width: 155,
              height: 157,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 24),
            Text(
              // Default + any caller-passed English key goes through the
              // string map so Arabic UI never shows raw English.
              t(context, message),
              style: tt.titleMedium?.copyWith(color: c.inkMuted),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: c.crimson,
                  foregroundColor: c.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BlTheme.radiusField),
                  ),
                ),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
            if (secondaryActionLabel != null &&
                onSecondaryAction != null) ...<Widget>[
              const SizedBox(height: 8),
              TextButton(
                onPressed: onSecondaryAction,
                child: Text(
                  secondaryActionLabel!,
                  style: tt.labelLarge?.copyWith(color: c.crimson),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
