import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../providers/user_provider.dart';
import 'user_service.dart';

/// Profile-photo flow (Stage 7): pick from gallery -> show local file while
/// uploading -> Firebase Storage `users/{uid}/avatar.jpg` -> save the download
/// URL to the user document, [UserProvider] and the AppPrefs cache.
class AvatarService {
  AvatarService._();

  static final ImagePicker _picker = ImagePicker();

  /// Lets the user pick a photo and uploads it. Returns true on success.
  /// The picked local path is applied to the provider immediately so the UI
  /// shows it while the upload runs.
  static Future<bool> pickAndUpload(
    UserProvider provider, {
    ImageSource source = ImageSource.gallery,
  }) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked == null) return false;
      final String? uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return false;

      // Show the local file instantly (one write pattern: provider first).
      provider.updateProfile(avatarPath: picked.path);
      await UserService.persistAll(provider);

      final Reference ref =
          FirebaseStorage.instance.ref('users/$uid/avatar.jpg');
      await ref.putFile(File(picked.path));
      final String url = await ref.getDownloadURL();

      provider.updateProfile(avatarUrl: url, avatarPath: '');
      await UserService.persistAll(provider);
      return true;
    } catch (e) {
      debugPrint('pickAndUpload failed: $e');
      return false;
    }
  }
}
