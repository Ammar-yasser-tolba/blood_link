import 'package:flutter/material.dart';

import '../../core/theme/bl_colors.dart';
import '../../l10n/app_strings.dart';
import 'bl_button.dart';

/// Centered empty state: illustration + message. Used by every list screen.
class BlEmptyState extends StatelessWidget {
  const BlEmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: c.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: c.crimson),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: c.inkMuted),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 16),
              BlButton(
                label: actionLabel!,
                onPressed: onAction,
                variant: BlButtonVariant.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Full-area loading spinner.
class BlLoadingView extends StatelessWidget {
  const BlLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

/// Error message + retry button.
class BlErrorView extends StatelessWidget {
  const BlErrorView({super.key, this.message, this.onRetry});

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.error_outline_rounded, size: 40, color: c.danger),
            const SizedBox(height: 12),
            Text(
              message ?? t(context, 'Something went wrong. Try again.'),
              textAlign: TextAlign.center,
              style: tt.bodyMedium?.copyWith(color: c.inkMuted),
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: 16),
              BlButton(
                label: t(context, 'Retry'),
                onPressed: onRetry,
                variant: BlButtonVariant.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// loading / error / child switch used by list screens.
class BlStatusView extends StatelessWidget {
  const BlStatusView({
    super.key,
    required this.child,
    this.loading = false,
    this.error = false,
    this.errorMessage,
    this.onRetry,
    this.empty = false,
    this.emptyMessage,
  });

  final Widget child;
  final bool loading;
  final bool error;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final bool empty;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (loading) return const BlLoadingView();
    if (error) {
      return BlErrorView(message: errorMessage, onRetry: onRetry);
    }
    if (empty) {
      return BlEmptyState(message: emptyMessage ?? t(context, 'No matches'));
    }
    return child;
  }
}
