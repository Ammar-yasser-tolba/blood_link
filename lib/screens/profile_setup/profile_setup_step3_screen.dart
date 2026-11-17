import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/constants/profile_setup_copy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/user_model.dart';
import '../../providers/user_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/app_primary_button.dart';
import '../../widgets/dashed_border_box.dart';
import 'widgets/profile_setup_avatar_header.dart';
import 'widgets/profile_setup_page.dart';

class ProfileSetupStep3Screen extends StatelessWidget {
  const ProfileSetupStep3Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final UserModel user = context.watch<UserProvider>().user;

    return ProfileSetupPage(
      subtitle: profileOptionalDescription,
      showSkip: true,
      pinFooter: true,
      onBack: () => Navigator.of(context).maybePop(),
      onSkip: () => _goHome(context),
      content: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const ProfileSetupAvatarHeader(
              icon: Icons.person_outline_rounded,
              title: 'Upload Your Image',
            ),
            const SizedBox(height: AppSpacing.profileUploadTopGap),
            SizedBox(
              height: AppSpacing.profileUploadBoxHeight,
              child: DashedBorderBox(
                color: AppColors.profileUploadBorder,
                child: Semantics(
                  button: true,
                  label: 'Upload your profile photo',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.image_outlined,
                            size: 34,
                            color: AppColors.profileUploadIcon,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Upload your profile photo',
                            style: AppTextStyles.uploadCaption,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text('Upload upto 1MP', style: AppTextStyles.uploadCaption),
          ],
        ),
      ),
      footer: AppPrimaryButton(
        label: 'Home',
        enabled: user.hasCustomAvatar,
        onPressed: () => _goHome(context),
      ),
    );
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (Route<dynamic> route) => false,
    );
  }
}
