import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../auth/data/core/app_validators.dart';
import '../../../../../core/constants/blood_groups.dart';
import '../../../../../core/constants/profile_options.dart';
import '../../../../../core/theme/bl_colors.dart';
import '../../../../../l10n/app_strings.dart';
import '../../../../auth/presentation/models/user_model.dart';
import '../../../../../core/navigation/app_navigator.dart';
import '../../../../auth/presentation/providers/user_provider.dart';
import '../../../../auth/data/services/user_service.dart';
import '../../../../../core/widgets/bl/bl_button.dart';
import '../../../../../core/widgets/bl/bl_card.dart';
import '../../../../../core/widgets/bl/bl_field.dart';
import '../../../../donors/presentation/widgets/blood_drop.dart';
import '../../../../community/presentation/screens/home/home_screen.dart';
import 'profile_setup_step2_screen.dart';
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
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  String? _mobileError;

  @override
  void initState() {
    super.initState();
    final UserModel user = context.read<UserProvider>().user;
    _nameController = TextEditingController(text: user.name);
    _mobileController = TextEditingController(text: user.mobile);
    // Validate the PREFILLED mobile too — _mobileError only recomputes
    // in onChanged, so an invalid stored number used to pass untouched.
    final String mobile = user.mobile.trim();
    if (mobile.isNotEmpty) _mobileError = AppValidators.mobile(mobile);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final UserModel user = context.watch<UserProvider>().user;
    final UserProvider provider = context.read<UserProvider>();
    // Egypt is the only country — the governorate list is the single
    // catalogue shared by every picker in the app.
    final List<String> governorates = profileGovernorates;

    return ProfileSetupPage(
      stepLabel: 'STEP 1 OF 3',
      tag: 'PERSONAL',
      title: t(context, 'Personal Information'),
      subtitle: t(
        context,
        'This is what other donors and requesters will see on your profile.',
      ),
      // Edit mode: back pops to More. First-time setup: back exits to Home
      // — never returns to auth screens.
      onBack: widget.isEdit
          ? () => Navigator.of(context).maybePop()
          : () => AppNavigator.resetTo(context, const HomeScreen()),
      footerCaption: t(context, 'Step 1 takes about 30 seconds'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          BlTextField(
            label: t(context, 'Your Name'),
            hint: t(context, 'Type name'),
            controller: _nameController,
            initialValue: user.name,
            textInputAction: TextInputAction.next,
            onChanged: (String value) {
              provider.updateProfile(name: value);
            },
          ),
          const SizedBox(height: 20),
          BlTextField(
            label: t(context, 'Mobile number'),
            hint: t(context, 'Type Number'),
            controller: _mobileController,
            initialValue: user.mobile,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            errorText:
                _mobileError == null ? null : t(context, _mobileError!),
            prefixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
              child: Text(
                '+20',
                style: tt.bodyMedium?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            onChanged: (String value) {
              provider.updateProfile(mobile: value);
              final String? error = value.trim().isEmpty
                  ? null
                  : AppValidators.mobile(value);
              setState(() => _mobileError = error);
            },
          ),
          const SizedBox(height: 20),
          BlDropdownField<String>(
            label: t(context, 'Blood group'),
            hint: t(context, 'Select group'),
            items: bloodGroups,
            value: user.bloodGroup,
            itemLabel: (String g) => g,
            leading: BloodDrop(
              width: 18,
              height: 24,
              color: c.crimson,
            ),
            onChanged: (String? value) {
              if (value != null) {
                provider.updateProfile(bloodGroup: value);
                UserService.persistAll(provider);
              }
            },
          ),
          const SizedBox(height: 20),
          BlDropdownField<String>(
            label: t(context, 'Governorate'),
            hint: t(context, 'Select governorate'),
            items: governorates,
            value: governorates.contains(user.city) ? user.city : null,
            onChanged: (String? value) {
              if (value != null) {
                provider.updateProfile(country: kCountryEgypt, city: value);
                UserService.persistAll(provider);
              }
            },
          ),
          const SizedBox(height: 20),
          Text(
            t(
              context,
              'Your blood group is used to match you with requests near you. You can change it later.',
            ),
            style: tt.bodySmall?.copyWith(color: c.hint),
          ),
          const SizedBox(height: 20),
          // ----- Did you know card -----
          BlCard(
            color: c.primarySoft,
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.lightbulb_outline_rounded,
                    size: 22, color: c.crimson),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        t(context, 'Did you know'),
                        style: tt.labelMedium?.copyWith(
                          color: c.primarySoftFg,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t(
                          context,
                          'O- donors can give to any blood group. One donation can help up to three patients.',
                        ),
                        style: tt.bodySmall?.copyWith(
                          color: c.primarySoftFg,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: BlButton(
        label: '${t(context, 'Next')} >',
        // Edit mode uses the same completeness gate — otherwise clearing
        // Name/BloodGroup/Governorate and tapping Next persists the
        // emptied values as a valid profile.
        expanded: true,
        height: 56,
        onPressed: (user.isPersonalInfoComplete && _mobileError == null)
            ? () {
                UserService.persistAll(provider);
                AppNavigator.push(
                  context,
                  ProfileSetupStep2Screen(isEdit: widget.isEdit),
                );
              }
            : null,
      ),
    );
  }
}
