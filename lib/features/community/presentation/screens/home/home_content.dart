import 'package:flutter/material.dart';

import '../../../../requests/data/models/blood_request_model.dart';
import '../../../../notifications/data/services/app_prefs.dart';

@immutable
class RecentlyViewedItem {
  const RecentlyViewedItem({
    required this.title,
    required this.bloodGroup,
    required this.hospital,
    required this.city,
    required this.date,
    required this.unitsLabel,
    required this.isUrgent,
    this.request,
  });

  final String title;
  final String bloodGroup;
  final String hospital;
  final String city;
  final String date;

  /// Real needed amount, e.g. "3 units" (empty when the request has none).
  final String unitsLabel;
  final bool isUrgent;

  /// The underlying request so the card can open its Post Details.
  final BloodRequestModel? request;
}

/// "Recently Viewed" rows = the requests the user actually opened (persisted
/// ids in [AppPrefs]), resolved against the live request list. Falls back to
/// the newest requests when nothing was viewed yet.
List<RecentlyViewedItem> recentlyViewedItems(
  List<BloodRequestModel> requests, {
  required String unitsSuffix,
  required String unitSuffix,
  String languageCode = 'en',
}) {
  final Map<String, BloodRequestModel> byId = <String, BloodRequestModel>{
    for (final BloodRequestModel r in requests)
      if (r.id != null) r.id!: r,
  };
  final List<BloodRequestModel> viewed = AppPrefs.recentlyViewedIds
      .map((String id) => byId[id])
      .whereType<BloodRequestModel>()
      .toList(growable: false);
  final List<BloodRequestModel> source = viewed.isNotEmpty
      ? viewed
      : requests.take(3).toList(growable: false);
  return source.map((BloodRequestModel request) {
    final String amount = request.amount?.trim() ?? '';
    return RecentlyViewedItem(
      title: request.title,
      bloodGroup: request.bloodType,
      hospital: request.hospitalName ?? '',
      city: request.city ?? '',
      date: request.dateLabel(languageCode) ?? '',
      unitsLabel: amount.isEmpty
          ? ''
          : '$amount ${amount == '1' ? unitSuffix : unitsSuffix}',
      isUrgent: request.isUrgent,
      request: request,
    );
  }).toList(growable: false);
}

/// Visual tone of an "Our Contribution" tile — mapped to theme colours in
/// the widget so both light and dark themes stay correct.
enum ContributionTone { donors, requests, urgent, users }

@immutable
class ContributionItem {
  const ContributionItem({
    required this.value,
    required this.label,
    required this.tone,
  });

  final String value;
  final String label;
  final ContributionTone tone;
}

/// Live "Our Contribution" tiles (4 in the new design). [values] are the
/// real Firestore counts in display order; [placeholder] is shown while the
/// first snapshots load.
List<ContributionItem> contributionItemsFor(
  List<String> labels,
  List<int> values,
  String placeholder,
) {
  const List<ContributionTone> tones = <ContributionTone>[
    ContributionTone.donors,
    ContributionTone.requests,
    ContributionTone.urgent,
    ContributionTone.users,
  ];
  return <ContributionItem>[
    for (int i = 0; i < labels.length && i < tones.length; i++)
      ContributionItem(
        value: i < values.length ? '${values[i]}' : placeholder,
        label: labels[i],
        tone: tones[i],
      ),
  ];
}
