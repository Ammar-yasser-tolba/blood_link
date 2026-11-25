import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../services/app_prefs.dart';

/// App-wide locale state. The selected language is persisted through
/// [AppPrefs] and applied by `MaterialApp.locale`.
class LocaleProvider extends ChangeNotifier {
  LocaleProvider() {
    final String? code = AppPrefs.language;
    if (code == 'ar') _locale = const Locale('ar');
  }

  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  bool get isArabic => _locale.languageCode == 'ar';

  void setLanguageCode(String code) {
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
