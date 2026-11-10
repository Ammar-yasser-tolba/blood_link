import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_routes.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/profile_options.dart';
import '../core/text_controller_sync.dart';
import '../core/user_provider.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/profile_widgets.dart';

/// Second profile setup step: date of birth, gender, donation preference and
/// an optional description.
class ProfileBasicInfoScreen extends StatefulWidget {
  const ProfileBasicInfoScreen({super.key});

  @override
  State<ProfileBasicInfoScreen> createState() => _ProfileBasicInfoScreenState();
}

class _ProfileBasicInfoScreenState extends State<ProfileBasicInfoScreen> {
  late final UserProvider _users;
  late final TextEditingController _dateController;
  late final TextEditingController _aboutController;

  @override
  void initState() {
    super.initState();
    _users = context.read<UserProvider>();

    final user = _users.user;
    _dateController = TextEditingController(
      text: user.dateOfBirth == null ? '' : _formatDate(user.dateOfBirth!),
    );
    _aboutController = TextEditingController(text: user.about);
    _users.addListener(_syncFromSharedState);
  }

  /// Mirrors values changed elsewhere into the editing buffers, so the screen
  /// always reflects the single shared user record.
  void _syncFromSharedState() {
    final dateOfBirth = _users.user.dateOfBirth;
    syncTextController(
      _dateController,
      dateOfBirth == null ? '' : _formatDate(dateOfBirth),
    );
    syncTextController(_aboutController, _users.user.about);
  }

  @override
  void dispose() {
    _users.removeListener(_syncFromSharedState);
    _dateController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  static String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Both Next and Skip continue to the optional photo step.
  void _openPhotoStep() {
    Navigator.of(context).pushNamed(AppRoutes.profilePhoto);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initialDate =
        _users.user.dateOfBirth ??
        DateTime(now.year - 18, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Select date of birth',
    );

    if (!mounted || picked == null) return;
    _users.updateDateOfBirth(picked);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;

    return ProfileStepScaffold(
      headerTitle: 'Profile Setup',
      subtitle:
          "It's Optional. You can fill it out later. Go to "
          'the next step by clicking the Skip button',
      actionLabel: 'Skip',
      onAction: _openPhotoStep,
      sectionTitle: 'Basic Information',
      avatarChild: const Icon(
        Icons.bloodtype_outlined,
        size: 26,
        color: AppColors.primary,
      ),
      formChildren: [
        // ----- Date of birth -----
        LabeledTextField(
          label: 'Date of Birth',
          hint: 'Select date',
          controller: _dateController,
          compact: true,
          borderRadius: AppSizes.profileFieldRadius,
          readOnly: true,
          onTap: _pickDate,
          suffixIcon: const Icon(
            Icons.calendar_today_outlined,
            size: 18,
            color: AppColors.iconMuted,
          ),
        ),
        const SizedBox(height: AppSizes.profileAgeGap),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            'Your age - ${user.age}',
            style: AppTextStyles.body,
          ),
        ),
        const SizedBox(height: AppSizes.profileTextFieldGap),

        // ----- Gender -----
        LabeledDropdownField<String>(
          label: 'Gender',
          hint: 'Select gender',
          value: user.gender.isEmpty ? null : user.gender,
          items: ProfileOptions.genders,
          itemLabel: (value) => value,
          onChanged: _users.updateGender,
        ),
        const SizedBox(height: AppSizes.profileDropdownGap),

        // ----- Donation preference -----
        LabeledDropdownField<String>(
          label: 'I Want to donate blood',
          hint: 'Select',
          value: user.wantsToDonateBlood.isEmpty
              ? null
              : user.wantsToDonateBlood,
          items: ProfileOptions.donateBloodOptions,
          itemLabel: (value) => value,
          onChanged: _users.updateWantsToDonateBlood,
        ),
        const SizedBox(height: AppSizes.profileDropdownGap),

        // ----- About yourself -----
        LabeledTextArea(
          label: 'About yourself',
          hint: 'Type about yourself',
          controller: _aboutController,
          onChanged: _users.updateAbout,
        ),
      ],
      actionButton: PrimaryButton(
        label: 'Next',
        onPressed: user.hasBasicInformation ? _openPhotoStep : null,
        height: AppSizes.profileButtonHeight,
        borderRadius: AppSizes.profileFieldRadius,
      ),
    );
  }
}
