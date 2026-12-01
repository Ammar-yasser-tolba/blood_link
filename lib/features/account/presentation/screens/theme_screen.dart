import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_strings.dart';
import '../providers/theme_provider.dart';
import '../../../../core/widgets/option_picker_screen.dart';

/// Theme picker — System / Light / Dark.
///
/// The choice is applied live through [ThemeProvider] and persisted via
/// AppPrefs, same pattern as the language preference.
class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  static List<String> _options(BuildContext context) => <String>[
        t(context, 'System'),
        t(context, 'Light'),
        t(context, 'Dark'),
      ];

  static int _indexOfMode(BuildContext context, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 1;
      case ThemeMode.dark:
        return 2;
      case ThemeMode.system:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Highlight the SELECTED mode — `mode` may read dark purely because
    // the auto-dark window is active, which would mis-select the picker.
    final ThemeMode current =
        context.watch<ThemeProvider>().selectedMode;
    final List<String> options = _options(context);
    return OptionPickerScreen(
      title: t(context, 'Theme'),
      options: options,
      confirmLabel: t(context, 'Save'),
      initialSelection: options[_indexOfMode(context, current)],
      onConfirm: (String label) {
        final int index = options.indexOf(label);
        if (index < 0) return;
        context.read<ThemeProvider>().setMode(
              index == 1
                  ? ThemeMode.light
                  : index == 2
                      ? ThemeMode.dark
                      : ThemeMode.system,
            );
        Navigator.of(context).maybePop();
      },
    );
  }
}
