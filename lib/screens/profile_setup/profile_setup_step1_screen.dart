import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/constants/blood_groups.dart';
import '../../core/constants/profile_options.dart';
import '../../core/constants/profile_setup_copy.dart';
import '../../models/user_model.dart';
import '../../navigation/app_navigator.dart';
import '../../providers/user_provider.dart';
import '../../services/user_service.dart';
import '../../widgets/app_dropdown_field.dart';
import '../../widgets/app_primary_button.dart';
import '../../widgets/app_text_field.dart';
import '../home/home_screen.dart';
import 'profile_setup_step2_screen.dart';
import 'widgets/profile_setup_avatar_header.dart';
import 'widgets/profile_setup_page.dart';
import '../../l10n/app_strings.dart';

class ProfileSetupStep1Screen extends StatelessWidget {
  const ProfileSetupStep1Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final UserModel user = context.watch<UserProvider>().user;
    final UserProvider provider = context.read<UserProvider>();

    return ProfileSetupPage(
      subtitle: profileSetupDescription,
      // Back exits setup to Home — never returns to auth screens.
      onBack: () => AppNavigator.resetTo(context, const HomeScreen()),
      content: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenPadding,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ProfileSetupAvatarHeader(
              icon: Icons.person_outline_rounded,
              title: t(context, 'Personal Information'),
            ),
            const SizedBox(height: AppSpacing.profileFormTopGap),
            AppTextField(
              label: t(context, 'Your Name'),
              hint: t(context, 'User name'),
              initialValue: user.name,
              textInputAction: TextInputAction.next,
              onChanged: (String value) {
                provider.updateProfile(name: value);
              },
            ),
            const SizedBox(height: AppSpacing.profileGroupGap),
            AppTextField(
              label: t(context, 'Mobile Number'),
              hint: t(context, 'User name'),
              initialValue: user.mobile,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              onChanged: (String value) {
                provider.updateProfile(mobile: value);
              },
            ),
            const SizedBox(height: AppSpacing.profileGroupGap),
            AppDropdownField<String>(
              label: t(context, 'Select Group'),
              hint: t(context, 'Blood group'),
              items: bloodGroups,
              value: user.bloodGroup,
              onChanged: (String? value) {
                if (value != null) {
                  provider.updateProfile(bloodGroup: value);
                  UserService.persistAll(provider);
                }
              },
            ),
            const SizedBox(height: AppSpacing.profilePickerGroupGap),
            AppDropdownField<String>(
              label: t(context, 'Country'),
              hint: t(context, 'Select country'),
              items: profileCountryOptions,
              value: user.country,
              onChanged: (String? value) {
                if (value != null) {
                  provider.updateProfile(country: value);
                  UserService.persistAll(provider);
                }
              },
            ),
            const SizedBox(height: AppSpacing.profilePickerGroupGap),
            AppDropdownField<String>(
              label: t(context, 'City'),
              hint: t(context, 'Select city'),
              items: profileCityOptions,
              value: user.city,
              onChanged: (String? value) {
                if (value != null) {
                  provider.updateProfile(city: value);
                  UserService.persistAll(provider);
                }
              },
            ),
          ],
        ),
      ),
      footer: AppPrimaryButton(
        label: t(context, 'Next'),
        enabled: user.isPersonalInfoComplete,
        onPressed: () {
          UserService.persistAll(provider);
          AppNavigator.pushThemed(
            context,
            const ProfileSetupStep2Screen(),
          );
        },
      ),
    );
  }
}
