import 'package:flutter/material.dart';

import '../services/app_prefs.dart';
import '../widgets/option_picker_screen.dart';

/// Language picker — flow screen 46.
///
/// The app is currently English-only; the screen still persists the chosen
/// language code through [AppPrefs] so real translation can pick it up.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  /// Locale code stored for the last confirmed language.
  static const Map<String, String> _languageCodes = <String, String>{
    'English': 'en',
    'العربية': 'ar',
    'Français': 'fr',
    'Español': 'es',
    'Deutsch': 'de',
  };

  static const List<String> languages = <String>[
    'English',
    'العربية',
    'Français',
    'Español',
    'Deutsch',
  ];

  @override
  Widget build(BuildContext context) {
    return OptionPickerScreen(
      title: 'Language',
      options: languages,
      confirmLabel: 'Save',
      initialSelection: _languageCodes.entries
          .firstWhere(
            (entry) => entry.value == (AppPrefs.language ?? 'en'),
            orElse: () => _languageCodes.entries.first,
          )
          .key,
      onConfirm: (String language) {
        AppPrefs.setLanguage(_languageCodes[language] ?? 'en');
        Navigator.of(context).maybePop();
      },
    );
  }
}
