import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/profile_options.dart';
import '../../../../../core/theme/bl_colors.dart';
import '../../../../../core/theme/bl_theme.dart';
import '../../../../../core/utils/date_formatter.dart';
import '../../../../../l10n/app_strings.dart';
import '../../../../auth/presentation/models/user_model.dart';
import '../../../../../core/navigation/app_navigator.dart';
import '../../../../auth/presentation/providers/user_provider.dart';
import '../../../../requests/data/services/blood_data_provider.dart';
import '../../../../auth/data/services/user_service.dart';
import '../../../../../core/widgets/bl/bl_button.dart';
import '../../../../../core/widgets/bl/bl_field.dart';
import '../../../../community/presentation/widgets/donation_age_notice.dart';
import 'profile_setup_step3_screen.dart';
import 'widgets/profile_setup_page.dart';

class ProfileSetupStep2Screen extends StatefulWidget {
  const ProfileSetupStep2Screen({super.key, this.isEdit = false});

  /// Forwarded to step 3 — see [ProfileSetupStep1Screen.isEdit].
  final bool isEdit;

  @override
  State<ProfileSetupStep2Screen> createState() =>
      _ProfileSetupStep2ScreenState();
}

class _ProfileSetupStep2ScreenState extends State<ProfileSetupStep2Screen> {
  late final TextEditingController _aboutController;

  @override
  void initState() {
    super.initState();
    _aboutController = TextEditingController(
      text: context.read<UserProvider>().user.about,
    );
  }

  @override
  void dispose() {
    _aboutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final UserModel user = context.watch<UserProvider>().user;
    final UserProvider provider = context.read<UserProvider>();
    // Items are the raw 'Yes'/'No' catalogue values — the dropdown matches
    // `value` against them, so it must stay untranslated here.
    final String? donateValue = user.donateBloodEnabled == null
        ? null
        : (user.donateBloodEnabled! ? 'Yes' : 'No');
    return ProfileSetupPage(
      stepLabel: 'STEP 2 OF 3',
      tag: 'BASIC',
      title: t(context, 'Basic Information'),
      subtitle: t(
        context,
        'A few details that help hospitals and donors know you better.',
      ),
      showSkip: true,
      onBack: () => Navigator.of(context).maybePop(),
      onSkip: () {
        // About text already lives in the provider via onChanged —
        // persist it or skipping silently drops what the user typed.
        UserService.persistAll(context.read<UserProvider>());
        AppNavigator.push(
          context,
          ProfileSetupStep3Screen(isEdit: widget.isEdit),
        );
      },
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ----- Date of birth + age -----
          BlPickerField(
            label: t(context, 'Date of Birth'),
            hint: t(context, 'Select date'),
            icon: Icons.calendar_today_outlined,
            value: user.dateOfBirth == null
                ? null
                : formatDateLocalized(user.dateOfBirth!,
                    Localizations.localeOf(context).languageCode),
            onTap: () => _pickDate(context),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                t(context, 'Your age'),
                style: tt.bodySmall?.copyWith(color: c.hint),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${user.age ?? 0} ${t(context, 'years')}',
                  style: tt.bodySmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // DOB privacy note lives directly under the date/age fields,
          // not at the bottom of the scroll content near the Next button.
          Text(
            t(
              context,
              "Your date of birth is only used to confirm you're 18 or older. It never shows on your profile.",
            ),
            style: tt.bodySmall?.copyWith(color: c.hint),
          ),
          const SizedBox(height: 20),
          BlDropdownField<String>(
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
          const SizedBox(height: 20),
          // ----- I want to donate blood: Yes / Not now -----
          Text(
            t(context, 'I Want to donate blood').toUpperCase(),
            style: tt.labelMedium?.copyWith(
              color: c.ink,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: c.field,
              borderRadius: BorderRadius.circular(BlTheme.radiusField),
              border: Border.all(color: c.fieldBorder),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: <Widget>[
                _DonateOption(
                  label: t(context, 'Yes'),
                  selected: donateValue == 'Yes',
                  onTap: () => _setDonate(context, true),
                ),
                _DonateOption(
                  label: t(context, 'Not now'),
                  selected: donateValue == 'No',
                  onTap: () => _setDonate(context, false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // ----- About yourself -----
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                t(context, 'About yourself').toUpperCase(),
                style: tt.labelMedium?.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _aboutController,
                builder: (context, value, _) => Text(
                  '${value.text.length}/200',
                  style: tt.labelSmall?.copyWith(color: c.hint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Spec: the About box is a fixed 144px-tall area that scrolls
          // internally. A bounded height is required — BlTextField uses
          // expands:true for maxLines:null, which throws "infinite height"
          // inside the unbounded SingleChildScrollView and paints a grey
          // error box over the content (the faint overlapping text).
          SizedBox(
            height: 144,
            child: BlTextField(
              label: null,
              hint: t(context, 'Type about yourself'),
              controller: _aboutController,
              initialValue: user.about,
              maxLines: null,
              maxLength: 200,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              onChanged: (String value) {
                provider.updateProfile(about: value);
              },
            ),
          ),
        ],
      ),
      footer: BlButton(
        label: '${t(context, 'Next')} >',
        // Edit mode does not require completing optional fields.
        expanded: true,
        height: 56,
        onPressed: (widget.isEdit || user.isBasicInfoComplete)
            ? () {
                UserService.persistAll(context.read<UserProvider>());
                AppNavigator.push(
                  context,
                  ProfileSetupStep3Screen(isEdit: widget.isEdit),
                );
              }
            : null,
      ),
    );
  }

  bool _donateBusy = false;

  Future<void> _setDonate(BuildContext context, bool yes) async {
    if (_donateBusy) return; // rapid Yes/Not-now taps interleaved writes
    _donateBusy = true;
    // try/finally: persistAll/context.read can throw OUTSIDE their own
    // handlers — without this the busy flag stayed true forever and the
    // Yes/Not-now control died until the screen was recreated.
    try {
      await _setDonateInner(context, yes);
    } finally {
      _donateBusy = false;
    }
  }

  Future<void> _setDonateInner(BuildContext context, bool yes) async {
    final UserProvider provider = context.read<UserProvider>();
    final BloodDataProvider data = context.read<BloodDataProvider>();
    final bool? previous = provider.user.donateBloodEnabled;
    provider.updateProfile(donateBloodEnabled: yes);
    // Same write pattern as the Home Donate switch: user doc + AppPrefs,
    // then the donors collection so availability actually drives results.
    final bool persisted = await UserService.persistAll(provider);
    if (!persisted) {
      // Roll back the optimistic provider change — otherwise the UI
      // shows a preference Firestore never received. A null previous
      // value needs the explicit clear path (copyWith keeps on null).
      provider.updateProfile(
        donateBloodEnabled: previous,
        clearFields: previous == null
            ? const <String>{'donateBloodEnabled'}
            : const <String>{},
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Could not save. Try again.'))),
        );
      }
      return;
    }
    final UserModel u = provider.user;
    final bool donorOk = await data.setDonorAvailability(
          available: yes,
          name: u.name,
          bloodGroup: u.bloodGroup,
          city: u.city,
          phone: u.mobile,
        );
    if (!donorOk) {
      // The donors write failed (or was skipped for a missing blood
      // group) — roll the user-doc flag back too, or the profile says
      // "donor" while the directory never lists them.
      provider.updateProfile(
        donateBloodEnabled: previous,
        clearFields: previous == null
            ? const <String>{'donateBloodEnabled'}
            : const <String>{},
      );
      await UserService.persistAll(provider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Could not save. Try again.'))),
        );
      }
      return;
    }
    final int? age = provider.user.age;
    if (yes && age != null && age < 18 && context.mounted) {
      await showDonationAgeNotice(context);
    }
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

/// One half of the Yes / Not now segmented control.
class _DonateOption extends StatelessWidget {
  const _DonateOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Expanded(
      child: Material(
        color: selected ? c.crimson : Colors.transparent,
        borderRadius: BorderRadius.circular(BlTheme.radiusField - 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(BlTheme.radiusField - 4),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelMedium?.copyWith(
                color: selected ? c.onPrimary : c.inkMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
