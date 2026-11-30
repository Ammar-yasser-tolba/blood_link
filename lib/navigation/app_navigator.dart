import 'package:flutter/material.dart';

import '../services/assistant_nav_tracker.dart';

/// Plain Flutter navigation helpers.
///
/// Every transition in the app goes through [Navigator.push] /
/// [Navigator.pushReplacement] / [Navigator.pushAndRemoveUntil] with a
/// [MaterialPageRoute]. No named routes, no routing package.
///
/// Each route carries `RouteSettings.name = screen.runtimeType.toString()`
/// so [AssistantRouteObserver] can track the visible screen for the
/// floating accessibility assistant.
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

  static RouteSettings _settingsFor(Widget screen) =>
      RouteSettings(name: screen.runtimeType.toString());

  static Future<T?> push<T>(BuildContext context, Widget screen) {
    if (_isDuplicatePush(screen)) {
      return Future<T?>.value();
    }
    return Navigator.of(context).push<T>(MaterialPageRoute<T>(
      settings: _settingsFor(screen),
      builder: (_) => screen,
    ));
  }

  static Future<T?> pushReplacement<T>(BuildContext context, Widget screen) {
    return Navigator.of(context).pushReplacement<T, void>(
      MaterialPageRoute<T>(
        settings: _settingsFor(screen),
        builder: (_) => screen,
      ),
    );
  }

  /// Clears the whole stack (used after Login / Sign Up / profile setup).
  static Future<T?> resetTo<T>(BuildContext context, Widget screen) {
    // Kept as a direct tracker call: pushAndRemoveUntil's
    // didRemove+didPush ordering is fragile, the observer alone could
    // leave a stale entry.
    AssistantNavTracker.reset(screen.runtimeType.toString());
    return Navigator.of(context).pushAndRemoveUntil<T>(
      MaterialPageRoute<T>(
        settings: _settingsFor(screen),
        builder: (_) => screen,
      ),
      (_) => false,
    );
  }
}
