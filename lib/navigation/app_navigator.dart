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
  // Double-tap guard: pushing the SAME screen type twice within 500ms is a
  // duplicate tap, not two intentional navigations — drop the second push.
  static DateTime _lastPushAt = DateTime.fromMillisecondsSinceEpoch(0);
  static String? _lastPushScreen;

  static bool _isDuplicatePush(Widget screen) {
    final DateTime now = DateTime.now();
    final String key = screen.runtimeType.toString();
    final bool dup = key == _lastPushScreen &&
        now.difference(_lastPushAt) < const Duration(milliseconds: 500);
    if (!dup) {
      _lastPushScreen = key;
      _lastPushAt = now;
    }
    return dup;
  }

  static Future<T?> push<T>(BuildContext context, Widget screen) {
    if (_isDuplicatePush(screen)) {
      return Future<T?>.value();
    }
    return Navigator.of(context)
        .push<T>(MaterialPageRoute<T>(builder: (_) => screen));
  }

  static Future<T?> pushThemed<T>(BuildContext context, Widget screen) {
    if (_isDuplicatePush(screen)) {
      return Future<T?>.value();
    }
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
