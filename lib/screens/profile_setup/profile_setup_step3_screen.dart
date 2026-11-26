import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/constants/profile_setup_copy.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../models/user_model.dart';
import '../../navigation/app_navigator.dart';
import '../../providers/user_provider.dart';
import '../../services/avatar_service.dart';
import '../../services/user_service.dart';
import '../../widgets/app_primary_button.dart';
import '../../widgets/dashed_border_box.dart';
import '../../widgets/user_avatar.dart';
import '../home/home_screen.dart';
import 'widgets/profile_setup_avatar_header.dart';
import 'widgets/profile_setup_page.dart';
import '../../l10n/app_strings.dart';

class ProfileSetupStep3Screen extends StatefulWidget {
  const ProfileSetupStep3Screen({super.key, this.isEdit = false});

  /// True when opened from More's edit pencil: finishing pops back through
  /// the setup screens to the caller instead of resetting to Home.
  final bool isEdit;

  @override
  State<ProfileSetupStep3Screen> createState() =>
      _ProfileSetupStep3ScreenState();
}

class _ProfileSetupStep3ScreenState extends State<ProfileSetupStep3Screen> {
  bool _uploading = false;

  Future<void> _pickPhoto() async {
    if (_uploading) return;
    setState(() => _uploading = true);
    await AvatarService.pickAndUpload(context.read<UserProvider>());
    if (mounted) setState(() => _uploading = false);
  }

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
            ProfileSetupAvatarHeader(
              icon: Icons.person_outline_rounded,
              title: t(context, 'Upload Your Image'),
            ),
            const SizedBox(height: AppSpacing.profileUploadTopGap),
            SizedBox(
              height: AppSpacing.profileUploadBoxHeight,
              child: DashedBorderBox(
                color: AppColors.profileUploadBorder,
                child: Semantics(
                  button: true,
                  label: t(context, 'Upload your profile photo'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _pickPhoto,
                    child: Center(
                      child: _uploading
                          ? const CircularProgressIndicator()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                UserAvatar(
                                  size: 64,
                                  avatarUrl: user.avatarUrl,
                                  avatarPath: user.avatarPath,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  t(context, 'Upload your profile photo'),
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
            Text(t(context, 'Upload upto 1MP'), style: AppTextStyles.uploadCaption),
          ],
        ),
      ),
      footer: AppPrimaryButton(
        label: t(context, widget.isEdit ? 'Done' : 'Home'),
        // Edit mode must not force a photo upload — the button is the way
        // out of the flow.
        enabled: widget.isEdit || user.hasCustomAvatar,
        onPressed: () => _goHome(context),
      ),
    );
  }

  void _goHome(BuildContext context) {
    UserService.persistAll(context.read<UserProvider>());
    if (widget.isEdit) {
      // Stack is [caller, step1, step2, step3] — pop the three setup
      // screens to land back on the screen editing started from.
      final NavigatorState nav = Navigator.of(context);
      nav.pop();
      nav.pop();
      nav.pop();
      return;
    }
    AppNavigator.resetTo(context, const HomeScreen());
  }
}
