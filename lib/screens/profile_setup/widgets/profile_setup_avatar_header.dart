import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// The pink circular icon and section title shared by the profile steps.
class ProfileSetupAvatarHeader extends StatelessWidget {
  const ProfileSetupAvatarHeader({
    super.key,
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppSpacing.profileAvatarTopGap),
        Center(
          child: Container(
            width: AppSpacing.profileAvatarSize,
            height: AppSpacing.profileAvatarSize,
            decoration: const BoxDecoration(
              color: AppColors.profileAvatarSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 26, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: AppSpacing.profileAvatarTitleGap),
        Text(
          title,
          style: AppTextStyles.profileSectionTitle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
