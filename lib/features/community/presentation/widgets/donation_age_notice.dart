import 'package:flutter/material.dart';

import '../../../../l10n/app_strings.dart';
import '../../../account/presentation/screens/settings/widgets/confirmation_dialog.dart';

/// Soft informational notice shown when a user under 18 enables blood
/// donation. Never blocks — the choice is saved anyway; this only informs.
Future<void> showDonationAgeNotice(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) => SettingsConfirmationDialog(
      title: t(dialogContext, 'Donation age requirement'),
      message: t(
        dialogContext,
        'Blood donation is allowed from 18 years old. '
        'Your choice is saved anyway.',
      ),
      leftLabel: t(dialogContext, 'OK'),
      onLeft: () => Navigator.of(dialogContext).pop(),
    ),
  );
}
