import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_strings.dart';
import '../providers/locale_provider.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../../core/widgets/option_picker_screen.dart';

/// Language picker — flow screen 46.
///
/// English and Arabic are fully supported; the choice is applied live through
/// [LocaleProvider] and persisted via [AppPrefs]. Arabic renders RTL.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  static const Map<String, String> _languageCodes = <String, String>{
    'English': 'en',
    'العربية': 'ar',
  };

  static const List<String> languages = <String>['English', 'العربية'];

  @override
  Widget build(BuildContext context) {
    return OptionPickerScreen(
      title: t(context, 'Language'),
      options: languages,
      confirmLabel: t(context, 'Save'),
      initialSelection: _languageCodes.entries
          .firstWhere(
            // Seed from the ACTIVE locale — AppPrefs.language is only a
            // fallback and defaults to 'en' while a fresh install runs
            // Arabic, which used to highlight the wrong option.
            (entry) =>
                entry.value ==
                (context.read<LocaleProvider>().locale.languageCode),
            orElse: () => _languageCodes.entries.first,
          )
          .key,
      onConfirm: (String language) {
        final String code = _languageCodes[language] ?? 'en';
        AppPrefs.setLanguage(code);
        context.read<LocaleProvider>().setLanguageCode(code);
        Navigator.of(context).maybePop();
      },
    );
  }
}
