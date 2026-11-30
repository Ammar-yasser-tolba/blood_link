import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_prefs.dart';

/// App-wide theme mode state. The choice is persisted through [AppPrefs]
/// and applied by `MaterialApp.themeMode` (System / Light / Dark).
///
/// F22: an optional auto-dark schedule forces dark mode inside a nightly
/// hour window ([AppPrefs.autoDarkStart]..[AppPrefs.autoDarkEnd]) while
/// keeping the user's chosen mode the rest of the day.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider() {
    final String? mode = AppPrefs.theme;
    if (mode == 'light' || mode == 'dark') {
      _mode = mode == 'light' ? ThemeMode.light : ThemeMode.dark;
    }
    _autoDark = AppPrefs.autoDark;
    _autoDarkStart = AppPrefs.autoDarkStart;
    _autoDarkEnd = AppPrefs.autoDarkEnd;
    // Re-evaluate the schedule every minute so the theme flips at the
    // configured hour without an app restart.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (_autoDark) notifyListeners();
    });
  }

  ThemeMode _mode = ThemeMode.system;
  bool _autoDark = false;
  int _autoDarkStart = 19;
  int _autoDarkEnd = 7;
  Timer? _timer;

  ThemeMode get _selected => _mode;

  bool get autoDark => _autoDark;
  int get autoDarkStart => _autoDarkStart;
  int get autoDarkEnd => _autoDarkEnd;

  /// True while the current local time sits inside the night window.
  bool get _inNightWindow {
    final int h = DateTime.now().hour;
    if (_autoDarkStart <= _autoDarkEnd) {
      return h >= _autoDarkStart && h < _autoDarkEnd;
    }
    // Overnight window (e.g. 19 -> 7).
    return h >= _autoDarkStart || h < _autoDarkEnd;
  }

  /// The mode actually applied: dark inside the auto-dark window,
  /// otherwise the user's selected mode.
  ThemeMode get mode =>
      _autoDark && _inNightWindow ? ThemeMode.dark : _selected;

  /// The user's explicitly chosen mode BEFORE the auto-dark override —
  /// pickers must highlight this, not the effective [mode] (which can
  /// read "dark" purely because the night window is active).
  ThemeMode get selectedMode => _selected;

  void setMode(ThemeMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    AppPrefs.setTheme(mode.name);
    notifyListeners();
  }

  void setAutoDark(bool value) {
    if (value == _autoDark) return;
    _autoDark = value;
    AppPrefs.setAutoDark(value);
    notifyListeners();
  }

  void setAutoDarkHours(int start, int end) {
    _autoDarkStart = start;
    _autoDarkEnd = end;
    AppPrefs.setAutoDarkHours(start, end);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Convenience accessor used by widgets.
ThemeProvider themeProviderOf(BuildContext context) =>
    context.watch<ThemeProvider>();
