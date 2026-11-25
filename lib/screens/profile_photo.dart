import 'package:flutter/material.dart';

import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/profile_widgets.dart';

/// Third profile setup step: optional profile-photo upload.
class ProfilePhotoScreen extends StatelessWidget {
  const ProfilePhotoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ProfileStepScaffold(
      headerTitle: 'Profile Setup',
      subtitle:
          "It's Optional. You can fill it out later. Go to "
          'the next step by clicking the Skip button',
      actionLabel: 'Skip',
      onAction: () {
        // Destination (Home) is not part of the project yet.
      },
      sectionTitle: 'Upload Your Image',
      pinActionToBottom: true,
      formChildren: [
        DashedUploadBox(
          label: 'Upload your profile photo',
          onTap: () {
            // Photo picking is not wired: no image-picker service exists yet.
          },
        ),
        const SizedBox(height: AppSizes.profileUploadHintGap),
        const Text('Upload upto 1MP', style: AppTextStyles.caption),
      ],
      actionButton: PrimaryButton(
        // Empty callback: the Home screen is built out of order. The design's
        // pale state is kept until photo selection exists.
        label: 'Home',
        onPressed: () {},
        keepDisabledStyle: true,
        height: AppSizes.profileUploadButtonHeight,
        borderRadius: AppSizes.profileUploadBoxRadius,
      ),
    );
  }
}
