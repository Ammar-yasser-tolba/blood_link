import 'package:flutter/material.dart';

import '../services/app_prefs.dart';
import '../widgets/option_picker_screen.dart';

/// Select City — flow screen 48.
///
/// Static list of Egyptian governorates/cities. Picking one and pressing
/// Save persists the choice through [AppPrefs] and returns to the caller.
class SelectCityScreen extends StatelessWidget {
  const SelectCityScreen({super.key});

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
      title: 'Select City',
      options: egyptianCities,
      confirmLabel: 'Save',
      initialSelection: AppPrefs.city,
      onConfirm: (String city) {
        AppPrefs.setCity(city);
        Navigator.of(context).maybePop();
      },
    );
  }
}
