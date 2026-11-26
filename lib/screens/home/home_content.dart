import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../models/blood_request_model.dart';
import '../../services/app_prefs.dart';

/// The icon artwork used by the four "Activity As" cards.
enum ActivityArtwork { bloodDonor, bloodRecipient, createPost, bloodGiven }

@immutable
class ActivityItem {
  const ActivityItem({
    required this.title,
    required this.subtitle,
    required this.artwork,
    required this.iconWidth,
    required this.iconGap,
  });

  final String title;
  final String subtitle;
  final ActivityArtwork artwork;
  final double iconWidth;
  final double iconGap;
}

/// "Activity As" cards. Subtitles 0/1 are live Firestore counts supplied by
/// the caller; 2/3 are static hints.
List<ActivityItem> activityItemsFor(List<String> subtitles) {
  const List<ActivityArtwork> artworks = <ActivityArtwork>[
    ActivityArtwork.bloodDonor,
    ActivityArtwork.bloodRecipient,
    ActivityArtwork.createPost,
    ActivityArtwork.bloodGiven,
  ];
  const List<String> titles = <String>[
    'Blood Donor',
    'Blood Recepent',
    'Create Post',
    'Blood Given',
  ];
  const List<double> iconWidths = <double>[36, 20, 30, 20];
  const List<double> iconGaps = <double>[7, 10, 12, 10];
  return <ActivityItem>[
    for (int i = 0; i < titles.length; i++)
      ActivityItem(
        title: titles[i],
        subtitle: subtitles[i],
        artwork: artworks[i],
        iconWidth: iconWidths[i],
        iconGap: iconGaps[i],
      ),
  ];
}

@immutable
class RecentlyViewedItem {
  const RecentlyViewedItem({
    required this.title,
    required this.bloodGroup,
    required this.hospital,
    required this.date,
    this.request,
  });

  final String title;
  final String bloodGroup;
  final String hospital;
  final String date;

  /// The underlying request so the card can open its Post Details.
  final BloodRequestModel? request;
}

/// "Recently Viewed" rows = the requests the user actually opened (persisted
/// ids in [AppPrefs]), resolved against the live request list. Falls back to
/// the newest requests when nothing was viewed yet.
List<RecentlyViewedItem> recentlyViewedItems(
  List<BloodRequestModel> requests, {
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
    return RecentlyViewedItem(
      title: request.title,
      bloodGroup: request.bloodType,
      hospital: request.hospitalName ?? '',
      date: request.dateLabel(languageCode) ?? '',
      request: request,
    );
  }).toList(growable: false);
}

@immutable
class ContributionItem {
  const ContributionItem({
    required this.value,
    required this.label,
    required this.surfaceColor,
    required this.valueColor,
  });

  final String value;
  final String label;
  final Color surfaceColor;
  final Color valueColor;
}

/// Live "Our Contribution" tiles. [values] are the real Firestore counts in
/// display order; [placeholder] is shown while the first snapshots load.
List<ContributionItem> contributionItemsFor(
  List<String> labels,
  List<int> values,
  String placeholder,
) {
  const List<Color> surfaces = <Color>[
    AppColors.contributionBlueSurface,
    AppColors.contributionGreenSurface,
    AppColors.contributionPurpleSurface,
    AppColors.contributionPinkSurface,
    AppColors.contributionRedSurface,
    AppColors.contributionYellowSurface,
  ];
  const List<Color> valueColors = <Color>[
    AppColors.contributionBlueValue,
    AppColors.contributionGreenValue,
    AppColors.contributionPurpleValue,
    AppColors.contributionPinkValue,
    AppColors.contributionRedValue,
    AppColors.contributionYellowValue,
  ];
  return <ContributionItem>[
    for (int i = 0; i < labels.length; i++)
      ContributionItem(
        value: i < values.length ? '${values[i]}' : placeholder,
        label: labels[i],
        surfaceColor: surfaces[i % surfaces.length],
        valueColor: valueColors[i % valueColors.length],
      ),
  ];
}

@immutable
class RecentPostItem {
  const RecentPostItem({
    required this.title,
    required this.imageAsset,
    this.imageFit = BoxFit.cover,
  });

  final String title;
  final String imageAsset;
  final BoxFit imageFit;
}

/// Recent Post cards. Images live in `assets/recent_post/`; swapping a file
/// with the same name needs no code change. A missing file falls back to the
/// neutral placeholder in `RecentPostCard`'s errorBuilder.
const List<RecentPostItem> recentPostItems = <RecentPostItem>[
  RecentPostItem(
    title: 'Who can give blood\n- WHO',
    imageAsset: 'assets/recent_post/recent1.png',
  ),
  RecentPostItem(
    title: 'Post-donation\nadvice to blood...',
    imageAsset: 'assets/recent_post/recent2.png',
  ),
  RecentPostItem(
    // The design image is cut off by the right edge of the screen; only this
    // part of the title and photo is visible, so nothing was invented.
    title: 'Risks of dee...\nthrombosis:',
    imageAsset: 'assets/recent_post/recent3.png',
    imageFit: BoxFit.fill,
  ),
];
