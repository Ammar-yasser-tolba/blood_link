import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_validators.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/blood_groups.dart';
import '../../core/constants/profile_options.dart';
import '../../core/constants/profile_setup_copy.dart';
import '../../l10n/app_strings.dart';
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

class ProfileSetupStep1Screen extends StatefulWidget {
  const ProfileSetupStep1Screen({super.key, this.isEdit = false});

  /// True when opened from More's edit pencil: back pops to the caller and
  /// finishing returns there instead of resetting to Home.
  final bool isEdit;

  @override
  State<ProfileSetupStep1Screen> createState() =>
      _ProfileSetupStep1ScreenState();
}

class _ProfileSetupStep1ScreenState extends State<ProfileSetupStep1Screen> {
  String? _mobileError;

  @override
  Widget build(BuildContext context) {
    final UserModel user = context.watch<UserProvider>().user;
    final UserProvider provider = context.read<UserProvider>();
    final List<String> cityItems =
        profileCitiesFor(user.country ?? profileCountryOptions.first);

    return ProfileSetupPage(
      subtitle: profileSetupDescription,
      // Edit mode: back pops to More. First-time setup: back exits to Home
      // — never returns to auth screens.
      onBack: widget.isEdit
          ? () => Navigator.of(context).maybePop()
          : () => AppNavigator.resetTo(context, const HomeScreen()),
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
              hint: t(context, 'Type mobile number'),
              initialValue: user.mobile,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              errorText: _mobileError == null
                  ? null
                  : t(context, _mobileError!),
              onChanged: (String value) {
                provider.updateProfile(mobile: value);
                final String? error = value.trim().isEmpty
                    ? null
                    : AppValidators.mobile(value);
                setState(() => _mobileError = error);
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
                  // Keep the city only when it belongs to the new country.
                  provider.updateProfile(
                    country: value,
                    city: profileCitiesFor(value).contains(user.city)
                        ? user.city
                        : '',
                  );
                  UserService.persistAll(provider);
                }
              },
            ),
            const SizedBox(height: AppSpacing.profilePickerGroupGap),
            AppDropdownField<String>(
              label: t(context, 'City'),
              hint: t(context, 'Select city'),
              items: cityItems,
              value: cityItems.contains(user.city) ? user.city : null,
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
        // Edit mode only blocks on an actively-invalid mobile; first-time
        // setup still requires every personal field.
        enabled: widget.isEdit
            ? _mobileError == null
            : user.isPersonalInfoComplete && _mobileError == null,
        onPressed: () {
          UserService.persistAll(provider);
          AppNavigator.pushThemed(
            context,
            ProfileSetupStep2Screen(isEdit: widget.isEdit),
          );
        },
      ),
    );
  }
}
