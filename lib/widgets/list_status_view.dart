import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_strings.dart';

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
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                t(context, 'Something went wrong. Try again.'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Color(0xFF6E6B6B)),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: onRetry,
                child: Text(
                  t(context, 'Retry'),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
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
