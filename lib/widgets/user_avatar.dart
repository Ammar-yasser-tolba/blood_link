import 'dart:io';

import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../services/user_service.dart';
import 'profile_widgets.dart';

/// The one avatar used everywhere in the app.
///
/// Resolution order: uploaded network image ([avatarUrl]) → local file while
/// uploading ([avatarPath]) → default [fallback] (the app's person-outline
/// avatar). Always clipped to a circle.
class UserAvatar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final String? url = avatarUrl;
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: BlColors.of(context).avatarFallback,
        backgroundImage: NetworkImage(url),
        onBackgroundImageError: (_, _) {},
        child: null,
      );
    }
    final String? path = avatarPath;
    if (path != null && path.isNotEmpty) {
      return CircleAvatar(
        radius: size / 2,
        backgroundColor: BlColors.of(context).avatarFallback,
        backgroundImage: FileImage(File(path)),
        onBackgroundImageError: (_, _) {},
      );
    }
    return fallback ?? ProfileAvatar(size: size);
  }
}

/// Avatar for ANOTHER user: loads their `avatarUrl` from the `users`
/// collection, then renders through [UserAvatar] (network -> local ->
/// default). Used by inbox rows and chat bubbles.
class RemoteUserAvatar extends StatelessWidget {
  const RemoteUserAvatar({super.key, required this.userId, this.size = 76});

  final String? userId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final String? id = userId;
    if (id == null || id.isEmpty) {
      return UserAvatar(size: size);
    }
    return FutureBuilder<Map<String, dynamic>?>(
      future: UserService.getUser(id),
      builder: (context, snapshot) {
        final String? url = snapshot.data?['avatarUrl'] as String?;
        return UserAvatar(size: size, avatarUrl: url);
      },
    );
  }
}
