import 'package:flutter/material.dart';

import '../../features/assistant/domain/services/assistant_nav_tracker.dart';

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
  // Double-tap guard: pushing the SAME screen instance twice within
  // 500ms is a duplicate tap, not two intentional navigations — drop the
  // second push. Identity (not runtimeType) is the key: two pushes of the
  // same screen TYPE with different arguments are legitimate navigation
  // and must never be deduped.
  static DateTime _lastPushAt = DateTime.fromMillisecondsSinceEpoch(0);
  static Widget? _lastPushScreen;

  static bool _isDuplicatePush(BuildContext context, Widget screen) {
    final DateTime now = DateTime.now();
    final bool inWindow =
        now.difference(_lastPushAt) < const Duration(milliseconds: 500);
    // identical() only catches const-canonicalized instances — two
    // separately-built `FooScreen()` pushes escape it. Also dedupe when
    // the TOP route is already this screen type inside the window
    // (the classic double-tap case); pushes of the same TYPE with
    // different arguments from a different top route still go through.
    final String typeName = screen.runtimeType.toString();
    final Route<dynamic>? top = ModalRoute.of(context);
    final bool dup = inWindow &&
        (identical(screen, _lastPushScreen) ||
            top?.settings.name == typeName);
    if (!dup) {
      _lastPushScreen = screen;
      _lastPushAt = now;
    }
    return dup;
  }

  static RouteSettings _settingsFor(Widget screen) =>
      RouteSettings(name: screen.runtimeType.toString());

  static Future<T?> push<T>(BuildContext context, Widget screen) {
    if (_isDuplicatePush(context, screen)) {
      return Future<T?>.value();
    }
    return Navigator.of(context).push<T>(MaterialPageRoute<T>(
      settings: _settingsFor(screen),
      builder: (_) => screen,
    ));
  }

  static Future<T?> pushReplacement<T>(BuildContext context, Widget screen) {
    // Same double-tap guard as push() — bottom-nav and post-login flows
    // route through here and were firing twice per fast double-tap.
    if (_isDuplicatePush(context, screen)) {
      return Future<T?>.value();
    }
    return Navigator.of(context).pushReplacement<T, void>(
      MaterialPageRoute<T>(
        settings: _settingsFor(screen),
        builder: (_) => screen,
      ),
    );
  }

  /// Clears the whole stack (used after Login / Sign Up / profile setup).
  static Future<T?> resetTo<T>(BuildContext context, Widget screen) {
    if (_isDuplicatePush(context, screen)) {
      return Future<T?>.value();
    }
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
