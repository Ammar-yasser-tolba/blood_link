import 'package:flutter/material.dart';

import '../navigation/app_navigator.dart';
import '../services/app_prefs.dart';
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

  static const List<String> _countries = <String>[
    'United States',
    'Bangladesh',
    'India',
    'Canada',
    'Egypt',
  ];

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
        if (onNext != null) {
          onNext!();
        } else {
          AppNavigator.pushThemed(context, const SelectCityScreen());
        }
      },
    );
  }
}
