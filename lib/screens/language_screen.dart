import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../providers/locale_provider.dart';
import '../services/app_prefs.dart';
import '../widgets/option_picker_screen.dart';

/// Language picker — flow screen 46.
///
/// English and Arabic are fully supported; the choice is applied live through
/// [LocaleProvider] and persisted via [AppPrefs]. Other listed languages are
/// remembered but fall back to English until translations exist.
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
      title: t(context, 'Language'),
      options: languages,
      confirmLabel: t(context, 'Save'),
      initialSelection: _languageCodes.entries
          .firstWhere(
            (entry) => entry.value == (AppPrefs.language ?? 'en'),
            orElse: () => _languageCodes.entries.first,
          )
          .key,
      onConfirm: (String language) {
        final String code = _languageCodes[language] ?? 'en';
        AppPrefs.setLanguage(code);
        // Only en/ar have translations; anything else falls back to English.
        context.read<LocaleProvider>().setLanguageCode(
              code == 'ar' ? 'ar' : 'en',
            );
        Navigator.of(context).maybePop();
      },
    );
  }
}
