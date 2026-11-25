import 'package:flutter/material.dart';

import '../widgets/option_picker_screen.dart';

/// Select City — flow screen 48.
///
/// Static list of Egyptian governorates/cities. Picking one and pressing
/// Save returns to the previous screen; the choice is not persisted yet.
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
    return const OptionPickerScreen(
      title: 'Select City',
      options: egyptianCities,
      confirmLabel: 'Save',
    );
  }
}
