import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/profile_options.dart';
import '../providers/user_provider.dart';
import '../services/app_prefs.dart';
import '../services/user_service.dart';
import '../widgets/option_picker_screen.dart';
import '../l10n/app_strings.dart';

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
        AppPrefs.setCity(governorate);
        AppPrefs.setCountry(kCountryEgypt);
        UserService.updateFields(
          context.read<UserProvider>(),
          <String, Object?>{
            'city': governorate,
            'country': kCountryEgypt,
          },
        );
        if (onSaved != null) {
          onSaved!();
        } else {
          Navigator.of(context).maybePop();
        }
      },
    );
  }
}
