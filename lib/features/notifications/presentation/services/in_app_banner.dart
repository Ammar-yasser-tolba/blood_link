import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/widgets/bl/bl_banner.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/services/app_prefs.dart';

/// Global in-app notification banner (T5).
///
/// Replaces the SnackBar path: every banner — live arrivals AND queued
/// notifications shown on app reopen — animates in at the top, stays
/// exactly [duration] (3 s), then auto-dismisses. Tap opens the target
/// immediately; a vertical swipe dismisses early. Banners are serialized
/// through a single queue so they never stack.
class InAppBanner {
  InAppBanner._();

  static const Duration duration = Duration(seconds: 3);
  static const Duration stagger = Duration(milliseconds: 3500);

  /// Set by main.dart so app-level callers (no screen context) can still
  /// reach the root Overlay and Navigator.
  static GlobalKey<NavigatorState>? navigatorKey;

  static final List<_BannerRequest> _queue = <_BannerRequest>[];
  static _BannerRequest? _current;
  static OverlayState? _overlay;

  /// Queues [message] for display. [onTap] runs on tap (target open);
  /// the banner then dismisses itself. [dedupeKey] distinguishes queue
  /// entries — two DIFFERENT notifications can share identical text, so
  /// callers should pass a stable id (notification id) when they have
  /// one; it defaults to [message] for text-only callers.
  static void show(
    BuildContext? context, {
    required String message,
    VoidCallback? onTap,
    String? dedupeKey,
  }) {
    // Prefer the ROOT navigator's overlay: Overlay.maybeOf returns the
    // NEAREST overlay, which inside a dialog/bottom-sheet is the nested
    // one — the banner would render clipped inside it (or be invisible).
    final OverlayState? overlay = navigatorKey?.currentState?.overlay ??
        (context == null ? null : Overlay.maybeOf(context));
    if (overlay == null) return;
    _overlay = overlay;
    // Dedupe: the same message already queued or on screen is dropped —
    // a push re-delivery or rapid double-notify must not stack copies.
    // Also cap the queue so a notification burst can't grow memory
    // unboundedly (oldest queued items are shed first).
    final String key = dedupeKey ?? message;
    if (_current?.key == key || _queue.any((r) => r.key == key)) {
      return;
    }
    const int maxQueued = 20;
    if (_queue.length >= maxQueued) _queue.removeAt(0);
    _queue.add(_BannerRequest(
        message: message, onTap: onTap, key: dedupeKey ?? message));
    if (AppPrefs.vibrateOnNotifications) {
      HapticFeedback.mediumImpact();
    }
    _pump();
  }

  static void _pump() {
    if (_current != null || _queue.isEmpty) return;
    final _BannerRequest req = _queue.removeAt(0);
    _current = req;
    // Re-resolve every pump: the cached OverlayState goes defunct after a
    // navigator reset/logout, and inserting into it throws — which used
    // to drain the whole queue in one shot.
    final OverlayState? overlay = navigatorKey?.currentState?.overlay ??
        _overlay;
    if (overlay == null) {
      _current = null;
      _pump();
      return;
    }
    late OverlayEntry entry;
    // Idempotent: onDismissed also fires from the overlay's dispose(),
    // so the queue must never stall when the entry is torn down early.
    bool notified = false;
    void notifyDismissed() {
      if (notified) return;
      notified = true;
      try {
        entry.remove();
      } catch (_) {}
      _current = null;
      _pump();
    }

    entry = OverlayEntry(
      builder: (BuildContext context) => _BannerOverlay(
        message: req.message,
        onTap: req.onTap,
        onDismissed: notifyDismissed,
      ),
    );
    try {
      overlay.insert(entry);
      _overlay = overlay;
    } catch (_) {
      // Overlay defunct (navigator reset / logout mid-queue): drop this
      // banner and keep pumping the rest instead of stalling the queue.
      _current = null;
      _pump();
    }
  }
}

class _BannerRequest {
  const _BannerRequest(
      {required this.message, this.onTap, required this.key});
  final String message;
  final VoidCallback? onTap;

  /// Queue-dedupe identity — distinct notifications may share text.
  final String key;
}

class _BannerOverlay extends StatefulWidget {
  const _BannerOverlay({
    required this.message,
    required this.onDismissed,
    this.onTap,
  });

  final String message;
  final VoidCallback? onTap;
  final VoidCallback onDismissed;

  @override
  State<_BannerOverlay> createState() => _BannerOverlayState();
}

class _BannerOverlayState extends State<_BannerOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
    // Exactly 3 seconds visible, then auto-dismiss.
    _timer = Timer(InAppBanner.duration, _close);
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    // .then without a catchError would leak an unhandled async error if
    // the controller is disposed mid-reverse; whenComplete always runs
    // onDismissed exactly once (it is idempotent).
    _ctrl.reverse().whenComplete(widget.onDismissed);
  }

  void _handleTap() {
    widget.onTap?.call();
    _close();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    // Always notify: the callback is idempotent, and this covers BOTH
    // early teardown and disposal mid-reverse (whose future never
    // completes once the controller is disposed).
    widget.onDismissed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final double top = MediaQuery.paddingOf(context).top + 8;
    return PositionedDirectional(
      top: top,
      start: 16,
      end: 16,
      child: SlideTransition(
        position: _slide,
        child: GestureDetector(
          // Tap anywhere opens the target; a vertical drag dismisses.
          onTap: _handleTap,
          onVerticalDragEnd: (DragEndDetails d) {
            if ((d.primaryVelocity ?? 0).abs() > 120) _close();
          },
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(BlTheme.radiusCard),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: c.shadow,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: BlNoticeBanner(
                message: widget.message,
                actionLabel: t(context, 'View'),
                onAction: _handleTap,
                onClose: _close,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
