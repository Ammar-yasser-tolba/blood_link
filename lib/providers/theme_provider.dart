import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_prefs.dart';

/// App-wide theme mode state. The choice is persisted through [AppPrefs]
/// and applied by `MaterialApp.themeMode` (System / Light / Dark).
class ThemeProvider extends ChangeNotifier {
  ThemeProvider() {
    final String? mode = AppPrefs.theme;
    if (mode == 'light' || mode == 'dark') {
      _mode = mode == 'light' ? ThemeMode.light : ThemeMode.dark;
    }
  }

  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  void setMode(ThemeMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    AppPrefs.setTheme(mode.name);
    notifyListeners();
  }
}

/// Convenience accessor used by widgets.
ThemeProvider themeProviderOf(BuildContext context) =>
    context.watch<ThemeProvider>();
