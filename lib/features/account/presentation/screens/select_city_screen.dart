import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/profile_options.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../auth/data/services/user_service.dart';
import '../../../../core/widgets/option_picker_screen.dart';
import '../../../../l10n/app_strings.dart';

/// Governorate selection — flow screen 48.
///
/// Options come from the shared [profileGovernorates] catalogue (Egyptian
/// governorates; the country is fixed to Egypt). Picking one and pressing
/// Save persists the choice through [AppPrefs] and the user document, then
/// returns to the caller.
class SelectCityScreen extends StatelessWidget {
  const SelectCityScreen({super.key, this.onSaved});

  /// Called instead of the default `maybePop` after the governorate is
  /// persisted.
  final VoidCallback? onSaved;

  @override
  Widget build(BuildContext context) {
    return OptionPickerScreen(
      title: t(context, 'Governorate'),
      options: profileGovernorates,
      confirmLabel: t(context, 'Save'),
      // Profile governorate is authoritative (Firestore-synced); the
      // device-local pref is only a fallback — a stale pref used to
      // preselect a governorate the user had already changed.
      initialSelection: () {
        final String profile =
            context.read<UserProvider>().user.city?.trim() ?? '';
        if (profile.isNotEmpty) return profile;
        return AppPrefs.city;
      }(),
      onConfirm: (String governorate) {
        final String? previousCity = AppPrefs.city;
        AppPrefs.setCity(governorate);
        AppPrefs.setCountry(kCountryEgypt);
        _persist(context, governorate, previousCity);
      },
    );
  }

  /// Persists the governorate to the users doc. On failure the device
  /// prefs are rolled back so they cannot diverge from Firestore, an
  /// error is shown, and the picker stays open for a retry.
  Future<void> _persist(
    BuildContext context,
    String governorate,
    String? previousCity,
  ) async {
    final UserProvider provider = context.read<UserProvider>();
    // updateFields updates the provider optimistically even on failure —
    // snapshot the profile values so both layers can be rolled back.
    final String? prevProfileCity = provider.user.city;
    final String? prevProfileCountry = provider.user.country;
    final bool ok = await UserService.updateFields(
      provider,
      <String, Object?>{
        'city': governorate,
        'country': kCountryEgypt,
      },
    );
    if (!context.mounted) return;
    if (!ok) {
      // Roll the pref back to the PREVIOUS value — or clear it when the
      // user never picked one, otherwise the failed write leaves an
      // unsaved governorate in AppPrefs.city.
      if (previousCity != null) {
        AppPrefs.setCity(previousCity);
      } else {
        AppPrefs.clearCity();
      }
      provider.updateProfileFields(
        <String, Object?>{
          'city': prevProfileCity,
          'country': prevProfileCountry,
        },
        clearFields: <String>{
          if (prevProfileCity == null) 'city',
          if (prevProfileCountry == null) 'country',
        },
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Could not save. Try again.'))),
      );
      return; // stay on the picker so the user can retry
    }
    if (onSaved != null) {
      onSaved!();
    } else {
      Navigator.of(context).maybePop();
    }
  }
}
