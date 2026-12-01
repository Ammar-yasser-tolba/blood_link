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

  /// Stack entries pair the screen name with the Route instance that
  /// produced it, so legitimate pushes of the SAME screen type (e.g. two
  /// different chats or profiles) are tracked as separate entries —
  /// name-only dedupe used to drop them and left a wrong "underlying"
  /// screen after the pop.
  static final List<_NavEntry> _stack = <_NavEntry>[];

  /// The whole stack was replaced by one screen (login reset, etc.).
  /// Called directly by `AppNavigator.resetTo` because the
  /// didRemove+didPush sequence of `pushAndRemoveUntil` is fragile.
  static void reset(String name) {
    _stack
      ..clear()
      ..add(_NavEntry(name));
    // The synthetic entry has no Route — the FIRST real push after a
    // reset must adopt it (same name) or replace it (different name).
    // Without this a phantom route-less entry lingered forever and a
    // later pop reported the reset target as the "current" screen.
    _adoptNextPush = true;
    currentScreenName.value = name;
  }

  static bool _adoptNextPush = false;

  /// A named page route was pushed. Always recorded — same-type pushes
  /// with different arguments are distinct screens. A route-less entry
  /// left by [reset] adopts the incoming route instead of duplicating.
  static void pushedName(String name, [Route<dynamic>? route]) {
    if (_adoptNextPush) {
      _adoptNextPush = false;
      final _NavEntry? last = _stack.isEmpty ? null : _stack.last;
      if (last != null && last.route == null) {
        _stack[_stack.length - 1] = _NavEntry(name, route);
        currentScreenName.value = name;
        return;
      }
      // Stack drifted (entries pushed between reset and now) — the
      // reset target never materialized as a real route, so drop the
      // phantom and start clean from the real push.
      _stack
        ..clear()
        ..add(_NavEntry(name, route));
      currentScreenName.value = name;
      return;
    }
    final _NavEntry? last = _stack.isEmpty ? null : _stack.last;
    if (last != null && last.name == name && last.route == null) {
      last.route = route;
    } else {
      _stack.add(_NavEntry(name, route));
    }
    currentScreenName.value = name;
  }

  /// Top screen was replaced in place (pushReplacement / didReplace).
  static void replacedName(
      String name, Route<dynamic>? oldRoute, Route<dynamic>? newRoute) {
    final int idx = _indexOfRoute(oldRoute);
    if (idx >= 0) {
      _stack[idx] = _NavEntry(name, newRoute);
    } else if (_stack.isEmpty) {
      _stack.add(_NavEntry(name, newRoute));
    } else {
      // oldRoute isn't tracked — it's an unnamed/untracked route sitting
      // on top of the last tracked screen. The replacement is ON TOP of
      // that screen, so push semantics are correct; overwriting _stack.last
      // would destroy the underlying page's entry.
      _stack.add(_NavEntry(name, newRoute));
    }
    currentScreenName.value = name;
  }

  /// A named route was popped. Removes the entry for THAT route instance
  /// (falling back to a top-name match) so out-of-order pops unwind the
  /// correct screen.
  static void poppedName(String name, [Route<dynamic>? route]) {
    final int idx = _indexOfRoute(route);
    if (idx >= 0) {
      _stack.removeAt(idx);
    } else if (_stack.isNotEmpty && _stack.last.name == name) {
      _stack.removeLast();
    }
    currentScreenName.value =
        _stack.isEmpty ? null : _stack.last.name;
  }

  /// A named route was removed without a pop (pushAndRemoveUntil, etc.).
  /// Removes the entry bound to THAT route instance. The name fallback
  /// only applies when no route was supplied — a provided route that is
  /// not tracked (e.g. already cleared by [reset]) must not remove a
  /// same-named NEW entry.
  static void removedName(String name, [Route<dynamic>? route]) {
    int idx = _indexOfRoute(route);
    if (idx < 0 && route == null) {
      for (int i = _stack.length - 1; i >= 0; i--) {
        if (_stack[i].name == name) {
          idx = i;
          break;
        }
      }
    }
    if (idx >= 0) _stack.removeAt(idx);
    currentScreenName.value =
        _stack.isEmpty ? null : _stack.last.name;
  }

  /// Index of the entry bound to [route], or -1. Entries created by
  /// [reset] have no route and never match.
  static int _indexOfRoute(Route<dynamic>? route) {
    if (route == null) return -1;
    for (int i = _stack.length - 1; i >= 0; i--) {
      if (identical(_stack[i].route, route)) return i;
    }
    return -1;
  }
}

/// One tracked screen: its route-settings name plus the Route instance
/// that pushed it (null for the synthetic entry created by [reset]).
class _NavEntry {
  _NavEntry(this.name, [this.route]);

  final String name;
  Route<dynamic>? route;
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
    if (name != null) AssistantNavTracker.pushedName(name, route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) {
      _overlayChanged(-1);
      return;
    }
    final String? name = _pageName(route);
    if (name != null) AssistantNavTracker.poppedName(name, route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final bool oldWasPopup = oldRoute is PopupRoute<dynamic>;
    if (oldWasPopup) _overlayChanged(-1);
    if (newRoute == null) return;
    if (newRoute is PopupRoute<dynamic>) {
      _overlayChanged(1);
      return;
    }
    final String? name = _pageName(newRoute);
    if (name == null) return;
    // A popup→page replace puts the page ON TOP of the current screen —
    // replacing _stack.last here would destroy the underlying page's
    // entry. Treat it as a push instead.
    if (oldWasPopup) {
      AssistantNavTracker.pushedName(name, newRoute);
      return;
    }
    AssistantNavTracker.replacedName(name, oldRoute, newRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) {
      _overlayChanged(-1);
      return;
    }
    final String? name = _pageName(route);
    if (name != null) AssistantNavTracker.removedName(name, route);
  }
}
