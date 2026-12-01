import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';

/// Shared loading / error state for list screens.
///
/// - [loading] true  -> centered spinner.
/// - [error]   true  -> message + Retry button calling [onRetry].
/// - otherwise       -> renders [child].
class ListStatusView extends StatelessWidget {
  const ListStatusView({
    super.key,
    required this.child,
    this.loading = false,
    this.error = false,
    this.onRetry,
  });

  final Widget child;
  final bool loading;
  final bool error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error) {
      final BlColors c = context.bl;
      final TextTheme tt = Theme.of(context).textTheme;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                t(context, 'Something went wrong. Try again.'),
                textAlign: TextAlign.center,
                style: tt.bodyMedium?.copyWith(color: c.inkMuted),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: onRetry,
                child: Text(
                  t(context, 'Retry'),
                  style: tt.bodyMedium?.copyWith(
                    color: c.crimson,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return child;
  }
}
