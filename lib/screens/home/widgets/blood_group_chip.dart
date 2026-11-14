import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/blood_drop.dart';

class BloodGroupChip extends StatelessWidget {
  const BloodGroupChip({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.bloodChipRadius),
        side: const BorderSide(color: AppColors.primaryBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: AppSpacing.bloodChipHeight,
          child: Center(
            child: BloodDrop(
              width: 28,
              height: 34,
              color: AppColors.primary,
              label: label,
              labelStyle: AppTextStyles.bloodGroupLabel,
            ),
          ),
        ),
      ),
    );
  }
}
