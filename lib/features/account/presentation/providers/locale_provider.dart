import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../notifications/data/services/app_prefs.dart';

/// App-wide locale state. The selected language is persisted through
/// [AppPrefs] and applied by `MaterialApp.locale`.
class LocaleProvider extends ChangeNotifier {
  LocaleProvider() {
    final String? code = AppPrefs.language;
    if (code != null && (code == 'ar' || code == 'en')) {
      _locale = Locale(code);
    }
  }

  // Arabic-first app: an untouched install defaults to Arabic, not English.
  Locale _locale = const Locale('ar');

  Locale get locale => _locale;

  bool get isArabic => _locale.languageCode == 'ar';

  void setLanguageCode(String code) {
    // Only supported locales may be persisted — anything else would
    // produce an unsupported Locale and break string lookups.
    if (code != 'ar' && code != 'en') return;
    final Locale next = Locale(code);
    if (next == _locale) return;
    _locale = next;
    AppPrefs.setLanguage(code);
    notifyListeners();
  }
}

/// Convenience accessor used by widgets.
LocaleProvider localeProviderOf(BuildContext context) =>
    context.watch<LocaleProvider>();
