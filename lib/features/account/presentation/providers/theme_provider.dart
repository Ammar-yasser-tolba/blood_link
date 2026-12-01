import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../notifications/data/services/app_prefs.dart';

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
    // configured hour without an app restart. Only notify when the
    // effective mode actually CHANGED — the old code rebuilt the whole
    // app every minute around the clock.
    // NB: `mode` is shadowed by the local String? above — use this.mode.
    bool lastEffective = this.mode == ThemeMode.dark;
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!_autoDark) return;
      final bool nowDark = this.mode == ThemeMode.dark;
      if (nowDark != lastEffective) {
        lastEffective = nowDark;
        notifyListeners();
      }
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
    // start == end is a degenerate window (never dark / always dark
    // depending on branch) — reject it instead of silently storing a
    // schedule that can never activate as intended.
    if (start == end || start < 0 || start > 23 || end < 0 || end > 23) {
      return;
    }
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
