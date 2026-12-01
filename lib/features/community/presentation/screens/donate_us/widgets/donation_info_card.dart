import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../../../../../donors/presentation/widgets/blood_drop.dart';
import '../../../../../../l10n/app_strings.dart';

/// The red donation information card on the Donate Us screen.
class DonationInfoCard extends StatelessWidget {
  const DonationInfoCard({
    super.key,
    this.onEmailTap,
    this.onPhoneTap,
  });

  final VoidCallback? onEmailTap;
  final VoidCallback? onPhoneTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(20),
      decoration: BoxDecoration(
        color: c.crimson,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _CardIllustration(),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  t(context, 'You can help us by donating if you want to'),
                  style: tt.bodyMedium?.copyWith(
                    color: c.onPrimary,
                    height: 1.5,
                  ),
                ),
                Text(
                  t(context, 'help our activities'),
                  style: tt.bodyMedium?.copyWith(
                    color: c.onPrimary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  t(context, 'For donate pleas contact us:'),
                  style: tt.bodyMedium?.copyWith(
                    color: c.onPrimary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                _ContactRow(
                  icon: Icons.alternate_email,
                  // Displayed address MUST match the mailto target in
                  // donate_us_screen.dart ('info@bloodlink.app').
                  label: 'info@bloodlink.app',
                  semanticsLabel: 'Email info at bloodlink dot app',
                  onTap: onEmailTap,
                ),
                const SizedBox(height: 6),
                _ContactRow(
                  icon: null,
                  label: '+2010012345678',
                  semanticsLabel: 'Phone number',
                  onTap: onPhoneTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Semantics(
      label: 'Donation blood drop illustration',
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: c.onPrimary,
          borderRadius: BorderRadius.circular(BlTheme.radiusField),
        ),
        child: Center(
          child: BloodDrop(
            width: 30,
            height: 34,
            color: c.crimson,
          ),
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
  });

  final IconData? icon;
  final String label;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      label: semanticsLabel,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 16, color: c.onPrimary),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(color: c.onPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
