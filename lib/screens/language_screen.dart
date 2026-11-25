import 'package:flutter/material.dart';

import '../widgets/option_picker_screen.dart';

/// Language picker — flow screen 46.
///
/// The app is English-only today: the screen looks like the design (pick one,
/// then Save) and only remembers the selected option for this session.
/// No translation support is wired.
class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  /// Last option confirmed on this screen. Session-only memory.
  static String selectedLanguage = 'English';

  static const List<String> languages = <String>[
    'English',
    'العربية',
    'Français',
    'Español',
    'Deutsch',
  ];

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  @override
  Widget build(BuildContext context) {
    return OptionPickerScreen(
      title: 'Language',
      options: LanguageScreen.languages,
      confirmLabel: 'Save',
      initialSelection: LanguageScreen.selectedLanguage,
      onConfirm: (String language) {
        LanguageScreen.selectedLanguage = language;
        Navigator.of(context).maybePop();
      },
    );
  }
}
