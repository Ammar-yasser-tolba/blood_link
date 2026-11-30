import 'package:flutter/material.dart';

/// Tracks which screen is on top of the root Navigator so the floating
/// accessibility assistant knows where it is.
///
/// Route names come from `RouteSettings.name`, which `AppNavigator`
/// sets to `screen.runtimeType.toString()` on every MaterialPageRoute.
/// [AssistantRouteObserver] (registered on the root Navigator) keeps the
/// stack in sync for pushes, replacements, pops, removes and dialogs —
/// raw `Navigator.maybePop`/back-button pops are covered too. Routes
/// pushed without a name (private viewers, unnamed pages) are treated
/// as transparent: they never enter the stack.
class AssistantNavTracker {
  AssistantNavTracker._();

  /// Live value: the runtimeType NAME of the top screen
  /// (e.g. `'HomeScreen'`), or null when the stack is empty/unknown.
  static final ValueNotifier<String?> currentScreenName =
      ValueNotifier<String?>(null);

  static final List<String> _stack = <String>[];

  /// The whole stack was replaced by one screen (login reset, etc.).
  /// Called directly by `AppNavigator.resetTo` because the
  /// didRemove+didPush sequence of `pushAndRemoveUntil` is fragile.
  static void reset(String name) {
    _stack
      ..clear()
      ..add(name);
    currentScreenName.value = name;
  }

  /// A named page route was pushed. A repeat of the current top name is
  /// treated as a replace (dedupes the reset()+didPush pair).
  static void pushedName(String name) {
    if (_stack.isEmpty || _stack.last != name) _stack.add(name);
    currentScreenName.value = name;
  }

  /// Top screen was replaced in place (pushReplacement / didReplace).
  static void replacedName(String name) {
    if (_stack.isEmpty) {
      _stack.add(name);
    } else {
      _stack[_stack.length - 1] = name;
    }
    currentScreenName.value = name;
  }

  /// Top PAGE route was popped. Only pops when the name matches the top
  /// entry — out-of-order unnamed routes are ignored by the observer.
  static void poppedName(String name) {
    if (_stack.isNotEmpty && _stack.last == name) _stack.removeLast();
    currentScreenName.value =
        _stack.isEmpty ? null : _stack.last;
  }

  /// A named route was removed without a pop (pushAndRemoveUntil, etc.).
  /// Removes the LAST matching entry so duplicates unwind correctly.
  static void removedName(String name) {
    for (int i = _stack.length - 1; i >= 0; i--) {
      if (_stack[i] == name) {
        _stack.removeAt(i);
        break;
      }
    }
    currentScreenName.value =
        _stack.isEmpty ? null : _stack.last;
  }
}

/// NavigatorObserver that feeds [AssistantNavTracker] and counts
/// overlay routes (dialogs, modal bottom sheets) so the floating
/// assistant can hide while modal UI is up.
///
/// Register ONCE on the root MaterialApp:
/// `navigatorObservers: [AssistantRouteObserver()]`.
class AssistantRouteObserver extends NavigatorObserver {
  /// >0 while at least one PopupRoute (dialog / bottom sheet / popup
  /// menu) sits on the Navigator. Listened to by the floating button.
  static final ValueNotifier<int> overlayRoutesActive =
      ValueNotifier<int>(0);

  static void _overlayChanged(int delta) {
    final int next = overlayRoutesActive.value + delta;
    overlayRoutesActive.value = next < 0 ? 0 : next;
  }

  static String? _pageName(Route<dynamic> route) {
    if (route is! MaterialPageRoute<dynamic>) return null;
    final String? name = route.settings.name;
    return (name == null || name.isEmpty) ? null : name;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) {
      _overlayChanged(1);
      return;
    }
    final String? name = _pageName(route);
    if (name != null) AssistantNavTracker.pushedName(name);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) {
      _overlayChanged(-1);
      return;
    }
    final String? name = _pageName(route);
    if (name != null) AssistantNavTracker.poppedName(name);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute is PopupRoute<dynamic>) _overlayChanged(-1);
    if (newRoute == null) return;
    if (newRoute is PopupRoute<dynamic>) {
      _overlayChanged(1);
      return;
    }
    final String? name = _pageName(newRoute);
    if (name != null) AssistantNavTracker.replacedName(name);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) {
      _overlayChanged(-1);
      return;
    }
    final String? name = _pageName(route);
    if (name != null) AssistantNavTracker.removedName(name);
  }
}
