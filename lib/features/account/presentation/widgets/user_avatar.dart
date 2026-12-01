import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/utils/image_pipeline.dart';
import '../../../auth/data/services/user_service.dart';
import 'profile_widgets.dart';

/// The one avatar used everywhere in the app.
///
/// Resolution order: uploaded network image ([avatarUrl]) → local file while
/// uploading ([avatarPath]) → default [fallback] (the app's person-outline
/// avatar). Always clipped to a circle. A broken/stale [avatarUrl] now
/// falls back to the default avatar instead of rendering an empty circle
/// (T2: other users' photos must never show blank).
class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    this.size = 76,
    this.avatarUrl,
    this.avatarPath,
    this.fallback,
  });

  final double size;
  final String? avatarUrl;
  final String? avatarPath;

  /// Shown when there is no photo (defaults to [ProfileAvatar]).
  final Widget? fallback;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  bool _networkFailed = false;
  ImageStream? _stream;
  ImageStreamListener? _listener;
  String? _trackedUrl;
  String? _failedUrl;
  DateTime _failedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Side-effect moved OUT of build(): watching starts in initState /
  /// didUpdateWidget via [_syncWatch] (build used to mutate listener
  /// state mid-frame).
  void _syncWatch() {
    final String? url = widget.avatarUrl;
    if (url == null || url.isEmpty || url.startsWith('data:')) {
      _unwatch();
      return;
    }
    // A transient network failure used to be PERMANENT for the widget's
    // lifetime — allow one retry per minute per URL. The failure is
    // keyed to the URL that failed: a NEW avatarUrl must not inherit
    // the old URL's retry window.
    if (_failedUrl != null && url != _failedUrl) {
      _failedUrl = null;
      _networkFailed = false;
    }
    if (_networkFailed &&
        DateTime.now().difference(_failedAt) >
            const Duration(minutes: 1)) {
      _networkFailed = false;
      _failedUrl = null;
      _unwatch(); // force _watch to re-resolve the same URL
    }
    if (!_networkFailed) _watch(url);
  }

  @override
  void initState() {
    super.initState();
    _syncWatch();
  }

  @override
  void didUpdateWidget(UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncWatch();
  }

  void _watch(String url) {
    if (_trackedUrl == url) return;
    _unwatch();
    _trackedUrl = url;
    _networkFailed = false;
    final ImageStream stream =
        NetworkImage(url).resolve(ImageConfiguration());
    _stream = stream;
    _listener = ImageStreamListener(
      (_, _) {},
      onError: (_, _) {
        if (mounted && _trackedUrl == url) {
          _failedAt = DateTime.now();
          _failedUrl = url;
          setState(() => _networkFailed = true);
          _scheduleRetry();
        }
      },
    );
    stream.addListener(_listener!);
  }

  void _scheduleRetry() {
    // The 1-minute retry window only re-arms inside _syncWatch (initState
    // / didUpdateWidget) — nothing rebuilt the widget at the deadline, so
    // a transient failure stayed failed until an unrelated rebuild.
    // Schedule the rebuild that re-arms it.
    Future<void>.delayed(const Duration(minutes: 1) +
        const Duration(seconds: 1), () {
      // setState alone only re-runs build() — _syncWatch (which clears
      // _networkFailed and re-arms the image watch) runs exclusively
      // from initState/didUpdateWidget, so the retry must invoke it
      // directly or the avatar stays on the fallback forever.
      if (mounted && _networkFailed) {
        _syncWatch();
        setState(() {});
      }
    });
  }

  void _unwatch() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
    _trackedUrl = null;
  }

  @override
  void dispose() {
    _unwatch();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = BlColors.of(context);
    final String? url = widget.avatarUrl;
    // Watch/unwatch lifecycle lives in [_syncWatch] (initState /
    // didUpdateWidget) — build must stay side-effect free.
    final Widget fallback =
        widget.fallback ?? ProfileAvatar(size: widget.size);
    // Firestore-backed avatar (fix round 2): `avatarUrl` may hold a
    // `data:image/...;base64,...` URI produced by ImagePipeline — render
    // it from memory, no network involved.
    if (url != null && url.startsWith('data:')) {
      final Uint8List? bytes = ImagePipeline.decodeBytes(url);
      if (bytes != null) {
        return CircleAvatar(
          radius: widget.size / 2,
          backgroundColor: c.avatarFallback,
          backgroundImage: MemoryImage(bytes),
          child: null,
        );
      }
      return fallback;
    }
    if (url != null && url.isNotEmpty && !_networkFailed) {
      return CircleAvatar(
        radius: widget.size / 2,
        backgroundColor: c.avatarFallback,
        backgroundImage: NetworkImage(url),
        child: null,
      );
    }
    final String? path = widget.avatarPath;
    if (path != null && path.isNotEmpty) {
      return CircleAvatar(
        radius: widget.size / 2,
        backgroundColor: c.avatarFallback,
        backgroundImage: FileImage(File(path)),
        onBackgroundImageError: (_, _) {},
        child: null,
      );
    }
    return fallback;
  }
}

/// Avatar for ANOTHER user: loads their `avatarUrl` from the `users`
/// collection, then renders through [UserAvatar] (network -> local ->
/// default). Used by inbox rows and chat bubbles.
///
/// Stateful so the [UserService.getUser] future is created ONCE per
/// avatar instance — a StatelessWidget rebuild used to hand
/// FutureBuilder a new future every time, re-firing the lookup and
/// flashing the fallback avatar mid-resolve.
class RemoteUserAvatar extends StatefulWidget {
  const RemoteUserAvatar({super.key, required this.userId, this.size = 76});

  final String? userId;
  final double size;

  @override
  State<RemoteUserAvatar> createState() => _RemoteUserAvatarState();
}

class _RemoteUserAvatarState extends State<RemoteUserAvatar> {
  Future<Map<String, dynamic>?>? _future;
  String? _futureFor;
  DateTime _fetchedAt = DateTime.fromMillisecondsSinceEpoch(0);

  Future<Map<String, dynamic>?> _futureForId(String id) {
    // Refresh at most once a minute per avatar: the cached future used to
    // live forever, so a user who changed their photo kept the OLD avatar
    // until the widget was destroyed. UserService.getUser has its own
    // TTL cache, so refetches inside the window are cheap.
    final bool stale = DateTime.now().difference(_fetchedAt) >
        const Duration(minutes: 1);
    if (_futureFor != id || (_future != null && stale)) {
      _futureFor = id;
      _fetchedAt = DateTime.now();
      _future = UserService.getUser(id);
    }
    return _future!;
  }

  @override
  void didUpdateWidget(RemoteUserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Parent rebuilds re-run this — that's the refresh trigger (no
    // per-avatar timers needed).
    if (widget.userId != oldWidget.userId) {
      _futureFor = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? id = widget.userId;
    if (id == null || id.isEmpty) {
      return UserAvatar(size: widget.size);
    }
    return FutureBuilder<Map<String, dynamic>?>(
      future: _futureForId(id),
      builder: (context, snapshot) {
        // is-check, not `as` — a corrupt doc with a non-string
        // avatarUrl would otherwise throw inside the builder.
        final Object? raw = snapshot.data?['avatarUrl'];
        final String? url = raw is String ? raw : null;
        return UserAvatar(size: widget.size, avatarUrl: url);
      },
    );
  }
}
