import 'package:flutter/material.dart';

class EmptyStateView extends StatelessWidget {
  final String message;

  const EmptyStateView({
    super.key,
    this.message = 'Sorry nothing found',
  });

  static const Color _slateText = Color(0xFF2C364D);

  @override
  Widget build(BuildContext context) {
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
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w400,
                color: _slateText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
