import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/user_provider.dart';
import '../services/app_prefs.dart';
import '../services/user_service.dart';
import '../widgets/option_picker_screen.dart';
import '../l10n/app_strings.dart';

/// Select City — flow screen 48.
///
/// Static list of Egyptian governorates/cities. Picking one and pressing
/// Save persists the choice through [AppPrefs] and returns to the caller.
class SelectCityScreen extends StatelessWidget {
  const SelectCityScreen({super.key, this.onSaved});

  /// Called instead of the default `maybePop` after the city is persisted.
  /// Used by the Country -> City flow to pop both picker screens at once.
  final VoidCallback? onSaved;

  static const List<String> egyptianCities = <String>[
    'Cairo',
    'Giza',
    'Alexandria',
    'Qalyubia',
    'Sharqia',
    'Dakahlia',
    'Gharbia',
    'Monufia',
    'Beheira',
    'Kafr El Sheikh',
    'Damietta',
    'Port Said',
    'Ismailia',
    'Suez',
    'Faiyum',
    'Beni Suef',
    'Minya',
    'Asyut',
    'Sohag',
    'Qena',
    'Luxor',
    'Aswan',
    'Red Sea',
    'New Valley',
    'Matrouh',
    'North Sinai',
    'South Sinai',
  ];

  @override
  Widget build(BuildContext context) {
    return OptionPickerScreen(
      title: t(context, 'Select City'),
      options: egyptianCities,
      confirmLabel: t(context, 'Save'),
      initialSelection: AppPrefs.city,
      onConfirm: (String city) {
        AppPrefs.setCity(city);
        UserService.updateField(
          context.read<UserProvider>(),
          field: 'city',
          value: city,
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
