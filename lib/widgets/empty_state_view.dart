import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';

class EmptyStateView extends StatelessWidget {
  final String message;

  const EmptyStateView({
    super.key,
    this.message = 'Sorry nothing found',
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
              message,
              style: tt.titleMedium?.copyWith(color: c.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
