import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../l10n/app_strings.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../screens/settings/widgets/confirmation_dialog.dart';
import '../../../auth/data/services/avatar_service.dart';

/// "Change photo / Cancel" dialog for the CURRENT user's own avatar.
///
/// Change photo opens the gallery picker, uploads to Storage and the new
/// photo appears everywhere the avatar is shown (avatarUrl stream).
Future<void> showChangePhotoDialog(BuildContext context) async {
  final bool? change = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => SettingsConfirmationDialog(
      title: t(dialogContext, 'Profile photo'),
      message: t(dialogContext, 'Choose a photo from your gallery.'),
      leftLabel: t(dialogContext, 'Cancel'),
      rightLabel: t(dialogContext, 'Change photo'),
      onLeft: () => Navigator.of(dialogContext).pop(false),
      onRight: () => Navigator.of(dialogContext).pop(true),
    ),
  );
  if (change != true || !context.mounted) return;
  await AvatarService.pickAndUpload(context.read<UserProvider>());
}
