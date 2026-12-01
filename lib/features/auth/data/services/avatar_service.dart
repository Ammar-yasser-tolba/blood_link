import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/utils/image_pipeline.dart';
import '../../presentation/providers/user_provider.dart';
import 'user_service.dart';

/// Profile-photo flow: pick from gallery -> ImagePipeline compress
/// (≤1024 px, <250 KB JPEG -> base64 data URI) -> store the data URI in
/// the user document's `avatarUrl` field.
///
/// Firebase Storage is not provisioned on the Spark plan, so the image
/// travels inside the `users` doc itself — every viewer (profile, post
/// author, chat header/bubbles, pledges) then sees the same photo via
/// the existing avatarUrl plumbing.
class AvatarService {
  AvatarService._();

  static final ImagePicker _picker = ImagePicker();

  /// Re-entrancy guard: a second tap while the picker/encode runs would
  /// race two uploads and leave whichever finishes last winning.
  static bool _busy = false;

  /// Lets the user pick a photo and stores it. Returns true on success.
  /// The picked local path is applied to the provider immediately so the
  /// UI shows it while the encode runs.
  static Future<bool> pickAndUpload(
    UserProvider provider, {
    ImageSource source = ImageSource.gallery,
  }) async {
    if (_busy) return false;
    _busy = true;
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
      );
      if (picked == null) return false;
      final String? uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return false;

      // Show the local file instantly — provider only, NO persistAll:
      // the picked path is device-local and must never reach Firestore
      // (persistAll strips avatarPath anyway, but skipping the write
      // also avoids a pointless round-trip).
      provider.updateProfile(avatarPath: picked.path);

      final Uint8List bytes = await picked.readAsBytes();
      final String dataUri = ImagePipeline.toBase64(
        ImagePipeline.compress(bytes),
      );

      provider.updateProfile(avatarUrl: dataUri, avatarPath: '');
      // persistAll now reports failure — the old void signature made a
      // failed write look like success ("photo saved" while offline).
      return await UserService.persistAll(provider);
    } catch (e) {
      debugPrint('pickAndUpload failed: ${e.runtimeType} $e');
      return false;
    } finally {
      _busy = false;
    }
  }
}
