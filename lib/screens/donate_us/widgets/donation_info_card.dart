import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/blood_drop.dart';
import '../../../l10n/app_strings.dart';

/// The red donation information card on the Donate Us screen.
///
/// UI only: the contact rows keep empty callbacks until the later wiring task.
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(AppSpacing.donateCardPadding),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppSpacing.donateCardRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _CardIllustration(),
          const SizedBox(width: AppSpacing.donateCardContentGap),
          Expanded(
            child: _CardCopy(
              onEmailTap: onEmailTap,
              onPhoneTap: onPhoneTap,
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
    return Semantics(
      label: 'Donation blood drop illustration',
      child: Container(
        width: AppSpacing.donateCardIconSize,
        height: AppSpacing.donateCardIconSize,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(
            AppSpacing.donateCardIconRadius,
          ),
        ),
        child: const Center(
          child: BloodDrop(
            width: 30,
            height: 34,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _CardCopy extends StatelessWidget {
  const _CardCopy({required this.onEmailTap, required this.onPhoneTap});

  final VoidCallback? onEmailTap;
  final VoidCallback? onPhoneTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          t(context, 'You can help us by donating if you want to'),
          style: AppTextStyles.donateCardBody,
        ),
        Text(t(context, 'help our activities'), style: AppTextStyles.donateCardBody),
        const SizedBox(height: 30),
        Text(
          t(context, 'For donate pleas contact us:'),
          style: AppTextStyles.donateCardBody,
        ),
        const SizedBox(height: 6),
        _ContactRow(
          icon: Icons.alternate_email,
          label: 'Info@mail.com',
          semanticsLabel: 'Email Info at mail dot com',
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
    return Semantics(
      label: semanticsLabel,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 8),
            ],
            Text(label, style: AppTextStyles.donateCardBody),
          ],
        ),
      ),
    );
  }
}
