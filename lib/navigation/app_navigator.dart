import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Plain Flutter navigation helpers.
///
/// Every transition in the app goes through [Navigator.push] /
/// [Navigator.pushReplacement] / [Navigator.pushAndRemoveUntil] with a
/// [MaterialPageRoute]. No named routes, no routing package.
///
/// [pushThemed] additionally wraps the screen in the app theme used by the
/// newer screens (same wrapper the old named-route table applied).
abstract final class AppNavigator {
  static void push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<dynamic>(builder: (_) => screen));
  }

  static void pushThemed(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<dynamic>(
        builder: (_) => Theme(data: buildAppTheme(), child: screen),
      ),
    );
  }

  static void pushReplacement(BuildContext context, Widget screen) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<dynamic>(builder: (_) => screen),
    );
  }

  /// Clears the whole stack (used after Login / Sign Up / profile setup).
  static void resetTo(BuildContext context, Widget screen) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<dynamic>(builder: (_) => screen),
      (_) => false,
    );
  }
}
