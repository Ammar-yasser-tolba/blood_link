import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/constants/profile_options.dart';
import '../../core/constants/profile_setup_copy.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/user_model.dart';
import '../../navigation/app_navigator.dart';
import '../../providers/user_provider.dart';
import '../../services/user_service.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_picker_field.dart';
import '../../widgets/app_primary_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/donation_age_notice.dart';
import 'profile_setup_step3_screen.dart';
import 'widgets/profile_setup_avatar_header.dart';
import 'widgets/profile_setup_page.dart';
import '../../l10n/app_strings.dart';

class ProfileSetupStep2Screen extends StatelessWidget {
  const ProfileSetupStep2Screen({super.key, this.isEdit = false});

  /// Forwarded to step 3 — see [ProfileSetupStep1Screen.isEdit].
  final bool isEdit;

  @override
  Widget build(BuildContext context) {
    final UserModel user = context.watch<UserProvider>().user;
    final UserProvider provider = context.read<UserProvider>();
    // Items are the raw 'Yes'/'No' catalogue values — the dropdown matches
    // `value` against them, so it must stay untranslated here.
    final String? donateValue = user.donateBloodEnabled == null
        ? null
        : (user.donateBloodEnabled! ? 'Yes' : 'No');

    return ProfileSetupPage(
      subtitle: profileOptionalDescription,
      showSkip: true,
      onBack: () => Navigator.of(context).maybePop(),
      onSkip: () {
        AppNavigator.pushThemed(
            context, ProfileSetupStep3Screen(isEdit: isEdit));
      },
      content: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ProfileSetupAvatarHeader(
              icon: Icons.cake_outlined,
              title: t(context, 'Basic Information'),
            ),
            const SizedBox(height: AppSpacing.profileBasicFormTopGap),
            AppPickerField(
              label: t(context, 'Date of Birth'),
              hint: t(context, 'Select date'),
              icon: Icons.calendar_today_outlined,
              value: user.dateOfBirth == null
                  ? null
                  : formatProfileDate(user.dateOfBirth!),
              onTap: () => _pickDate(context),
            ),
            const SizedBox(height: AppSpacing.profileAgeTopGap),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                'Your age - ${user.age ?? 0}',
                style: AppTextStyles.ageLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.profileAgeBottomGap),
            AppDropdownField<String>(
              label: t(context, 'Gender'),
              hint: t(context, 'Select gender'),
              items: profileGenderOptions,
              value: user.gender,
              onChanged: (String? value) {
                if (value != null) {
                  provider.updateProfile(gender: value);
                  UserService.persistAll(provider);
                }
              },
            ),
            const SizedBox(height: AppSpacing.profilePickerGroupGap),
            AppDropdownField<String>(
              label: t(context, 'I Want to donate blood'),
              hint: t(context, 'Select'),
              items: profileDonateOptions,
              value: donateValue,
              onChanged: (String? value) async {
                if (value != null) {
                  provider.updateProfile(donateBloodEnabled: value == 'Yes');
                  UserService.persistAll(provider);
                  final int? age = user.age;
                  if (value == 'Yes' && age != null && age < 18) {
                    await showDonationAgeNotice(context);
                  }
                }
              },
            ),
            const SizedBox(height: AppSpacing.profilePickerGroupGap),
            AppTextField(
              label: t(context, 'About yourself'),
              hint: t(context, 'Type about yourself'),
              initialValue: user.about,
              height: AppSpacing.profileAboutFieldHeight,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              onChanged: (String value) {
                provider.updateProfile(about: value);
              },
            ),
          ],
        ),
      ),
      footer: AppPrimaryButton(
        label: t(context, 'Next'),
        // Edit mode does not require completing optional fields.
        enabled: isEdit || user.isBasicInfoComplete,
        onPressed: () {
          UserService.persistAll(context.read<UserProvider>());
          AppNavigator.pushThemed(
              context, ProfileSetupStep3Screen(isEdit: isEdit));
        },
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final UserProvider provider = context.read<UserProvider>();
    final DateTime now = DateTime.now();
    final DateTime initialDate =
        provider.user.dateOfBirth ??
        DateTime(now.year - 25, now.month, now.day);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: t(context, 'Select date'),
    );

    if (picked != null && context.mounted) {
      provider.updateProfile(dateOfBirth: picked);
      UserService.persistAll(provider);
    }
  }
}
