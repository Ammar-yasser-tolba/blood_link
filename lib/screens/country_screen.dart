import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/app_prefs.dart';
import '../services/user_service.dart';
import '../core/constants/profile_options.dart';
import '../widgets/option_picker_screen.dart';
import 'select_city_screen.dart';
import '../l10n/app_strings.dart';

/// Country selection screen — flow screen 47.
///
/// Thin wrapper around the shared [OptionPickerScreen]: pick a country, then
/// Next continues to Select City (48) as shown in the flow.
class CountryScreen extends StatelessWidget {
  const CountryScreen({super.key, this.onBack, this.onNext});

  final VoidCallback? onBack;
  final VoidCallback? onNext;

  static const List<String> _countries = profileCountryOptions;

  @override
  Widget build(BuildContext context) {
    return OptionPickerScreen(
      title: t(context, 'Country'),
      options: _countries,
      confirmLabel: t(context, 'Next'),
      onBack: onBack,
      initialSelection: AppPrefs.country,
      onConfirm: (String country) {
        AppPrefs.setCountry(country);
        UserService.updateField(
          context.read<UserProvider>(),
          field: 'country',
          value: country,
        );
        if (onNext != null) {
          onNext!();
        } else {
          // City Save must land back on the CALLER (e.g. Settings), not on
          // this Country screen — pop City + Country together.
          AppNavigator.pushThemed(
            context,
            SelectCityScreen(
              onSaved: () {
                final NavigatorState nav = Navigator.of(context);
                nav.pop(); // Select City
                nav.pop(); // Country
              },
            ),
          );
        }
      },
    );
  }
}
