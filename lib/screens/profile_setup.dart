import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_routes.dart';
import '../core/app_sizes.dart';
import '../core/app_validators.dart';
import '../core/profile_options.dart';
import '../core/text_controller_sync.dart';
import '../core/user_provider.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/profile_widgets.dart';

/// Personal Information step of the profile setup flow.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late final UserProvider _users;
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;

  @override
  void initState() {
    super.initState();
    _users = context.read<UserProvider>();
    _nameController = TextEditingController(text: _users.user.name);
    _mobileController = TextEditingController(text: _users.user.mobileNumber);
    _users.addListener(_syncFromSharedState);
  }

  void _syncFromSharedState() {
    syncTextController(_nameController, _users.user.name);
    syncTextController(_mobileController, _users.user.mobileNumber);
  }

  @override
  void dispose() {
    _users.removeListener(_syncFromSharedState);
    _nameController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  String? _valueOrNull(String value) => value.isEmpty ? null : value;

  void _onNextPressed() {
    final user = _users.user;
    final nameError = AppValidators.name(_nameController.text);
    final mobileError = AppValidators.mobile(_mobileController.text);
    final detailsMissing =
        user.bloodGroup.isEmpty || user.country.isEmpty || user.city.isEmpty;

    if (nameError != null || mobileError != null || detailsMissing) return;

    _users.updateName(_nameController.text.trim());
    _users.updateMobileNumber(_mobileController.text.trim());

    Navigator.of(context).pushNamed(AppRoutes.profileBasicInfo);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;

    final canContinue =
        AppValidators.name(user.name) == null &&
        AppValidators.mobile(user.mobileNumber) == null &&
        user.bloodGroup.isNotEmpty &&
        user.country.isNotEmpty &&
        user.city.isNotEmpty;

    final cities = ProfileOptions.citiesFor(user.country);

    return ProfileStepScaffold(
      headerTitle: 'Profile Setup',
      subtitle:
          'Almost done :) For set your profile, fillup below '
          "informatio. It's easy, Just 3 easy stips.",
      sectionTitle: 'Personal Information',
      formChildren: [
        LabeledTextField(
          label: 'Your Name',
          hint: 'User name',
          controller: _nameController,
          compact: true,
          borderRadius: AppSizes.profileFieldRadius,
          onChanged: _users.updateName,
        ),
        const SizedBox(height: AppSizes.profileTextFieldGap),
        LabeledTextField(
          label: 'Mobile Number',
          hint: 'User name',
          controller: _mobileController,
          compact: true,
          borderRadius: AppSizes.profileFieldRadius,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
          onChanged: _users.updateMobileNumber,
        ),
        const SizedBox(height: AppSizes.profileTextFieldGap),
        LabeledDropdownField<String>(
          label: 'Select Group',
          hint: 'Blood group',
          value: _valueOrNull(user.bloodGroup),
          items: ProfileOptions.bloodGroups,
          itemLabel: (value) => value,
          onChanged: _users.updateBloodGroup,
        ),
        const SizedBox(height: AppSizes.profileDropdownGap),
        LabeledDropdownField<String>(
          label: 'Country',
          hint: 'Select country',
          value: _valueOrNull(user.country),
          items: ProfileOptions.countries,
          itemLabel: (value) => value,
          onChanged: _users.updateCountry,
        ),
        const SizedBox(height: AppSizes.profileDropdownGap),
        LabeledDropdownField<String>(
          label: 'City',
          hint: 'Select city',
          value: _valueOrNull(user.city),
          items: cities,
          itemLabel: (value) => value,
          onChanged: _users.updateCity,
        ),
      ],
      actionButton: PrimaryButton(
        label: 'Next',
        onPressed: canContinue ? _onNextPressed : null,
        height: AppSizes.profileButtonHeight,
        borderRadius: AppSizes.profileFieldRadius,
      ),
    );
  }
}
