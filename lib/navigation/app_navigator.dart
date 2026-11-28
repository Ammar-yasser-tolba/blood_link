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
  static Future<T?> push<T>(BuildContext context, Widget screen) {
    return Navigator.of(context)
        .push<T>(MaterialPageRoute<T>(builder: (_) => screen));
  }

  static Future<T?> pushThemed<T>(BuildContext context, Widget screen) {
    return Navigator.of(context).push<T>(
      MaterialPageRoute<T>(
        builder: (_) => Theme(data: buildAppTheme(), child: screen),
      ),
    );
  }

  static Future<T?> pushReplacement<T>(BuildContext context, Widget screen) {
    return Navigator.of(context).pushReplacement<T, void>(
      MaterialPageRoute<T>(builder: (_) => screen),
    );
  }

  static Future<T?> pushReplacementThemed<T>(
      BuildContext context, Widget screen) {
    return Navigator.of(context).pushReplacement<T, void>(
      MaterialPageRoute<T>(
        builder: (_) => Theme(data: buildAppTheme(), child: screen),
      ),
    );
  }

  /// Clears the whole stack (used after Login / Sign Up / profile setup).
  static Future<T?> resetTo<T>(BuildContext context, Widget screen) {
    return Navigator.of(context).pushAndRemoveUntil<T>(
      MaterialPageRoute<T>(builder: (_) => screen),
      (_) => false,
    );
  }
}
