import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_strings.dart';

/// Opens the system phone dialer for [phone]. If no dialer can handle the
/// `tel:` link (e.g. an emulator without a phone app), shows a snackbar with
/// the number so the user can still call manually — never fails silently.
Future<void> launchPhoneDialer(BuildContext context, String phone) async {
  final Uri uri = Uri(scheme: 'tel', path: phone);
  bool launched = false;
  try {
    launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    launched = false;
  }
  if (launched || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('${t(context, 'No dialer app found')}: $phone'),
    ),
  );
}
