import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_strings.dart';
import '../../features/donors/data/models/directory_listing_model.dart';

/// Opens Google Maps for a directory entry (organization / ambulance).
///
/// With coordinates: `geo:` intent first (native maps app), falling back to
/// the Google Maps web URL. Without coordinates: a name + governorate
/// search — the button is never dead.
Future<void> launchDirectoryMaps(
  BuildContext context,
  DirectoryListingModel item,
) async {
  final double? lat = item.latitude;
  final double? lng = item.longitude;
  final String label = Uri.encodeComponent(item.title);

  Uri uri;
  if (lat != null && lng != null) {
    uri = Uri.parse('geo:$lat,$lng?q=$lat,$lng($label)');
    bool launched = false;
    try {
      launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (launched || !context.mounted) return;
    // geo: unsupported — fall back to the web maps URL for the same place.
    uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
  } else {
    // No coordinates: search by name + governorate.
    final String query = Uri.encodeComponent(
      '${item.title} ${item.governorate ?? 'Egypt'}',
    );
    uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$query',
    );
  }

  bool launched = false;
  try {
    launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    launched = false;
  }
  if (launched || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(t(context, 'Could not open maps'))),
  );
}
