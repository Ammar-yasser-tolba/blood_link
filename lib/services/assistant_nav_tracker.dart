import 'package:flutter/foundation.dart';

/// Tracks which screen type is on top of the root Navigator so the
/// floating accessibility assistant knows where it is.
///
/// Pushes are reported by `AppNavigator` (the single navigation choke
/// point); pops are reported by [AssistantRouteObserver] because raw
/// `Navigator.maybePop`/back-button pops bypass `AppNavigator`.
class AssistantNavTracker {
  AssistantNavTracker._();

  /// Live value: the runtimeType of the top screen, or null when the
  /// stack is empty/unknown.
  static final ValueNotifier<Type?> currentScreenType =
      ValueNotifier<Type?>(null);

  static final List<Type> _stack = <Type>[];

  /// A screen was pushed on top.
  static void pushed(Type type) {
    _stack.add(type);
    currentScreenType.value = type;
  }

  /// The whole stack was replaced by one screen (login reset, etc.).
  static void reset(Type type) {
    _stack
      ..clear()
      ..add(type);
    currentScreenType.value = type;
  }

  /// Top screen was replaced in place (pushReplacement).
  static void replaced(Type type) {
    if (_stack.isEmpty) {
      _stack.add(type);
    } else {
      _stack[_stack.length - 1] = type;
    }
    currentScreenType.value = type;
  }

  /// Top PAGE route was popped (dialogs/bottom sheets are PopupRoutes
  /// and are filtered out by the observer before calling this).
  static void popped() {
    if (_stack.isNotEmpty) _stack.removeLast();
    currentScreenType.value =
        _stack.isEmpty ? null : _stack.last;
  }
}
