import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/blood_data_service.dart';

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

const List<ActivityItem> activityItems = <ActivityItem>[
  ActivityItem(
    title: 'Blood Donor',
    subtitle: '120 post',
    artwork: ActivityArtwork.bloodDonor,
    iconWidth: 36,
    iconGap: 7,
  ),
  ActivityItem(
    title: 'Blood Recepent',
    subtitle: '120 post',
    artwork: ActivityArtwork.bloodRecipient,
    iconWidth: 20,
    iconGap: 10,
  ),
  ActivityItem(
    title: 'Create Post',
    subtitle: "It's Easy! 3 Step",
    artwork: ActivityArtwork.createPost,
    iconWidth: 30,
    iconGap: 12,
  ),
  ActivityItem(
    title: 'Blood Given',
    subtitle: "It's Easy! 1 Step",
    artwork: ActivityArtwork.bloodGiven,
    iconWidth: 20,
    iconGap: 10,
  ),
];

@immutable
class RecentlyViewedItem {
  const RecentlyViewedItem({
    required this.title,
    required this.bloodGroup,
    required this.hospital,
    required this.date,
  });

  final String title;
  final String bloodGroup;
  final String hospital;
  final String date;
}

/// "Recently Viewed" rows derive from the canonical request list in
/// [BloodDataService] (first two requests, as in the design).
List<RecentlyViewedItem> get recentlyViewedItems =>
    BloodDataService.bloodRequests.take(2).map((request) {
      return RecentlyViewedItem(
        title: request.title,
        bloodGroup: request.bloodType,
        hospital: request.hospitalName ?? '',
        date: request.date ?? '',
      );
    }).toList(growable: false);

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

const List<ContributionItem> contributionItems = <ContributionItem>[
  ContributionItem(
    value: '1K+',
    label: 'Blood Donner',
    surfaceColor: AppColors.contributionBlueSurface,
    valueColor: AppColors.contributionBlueValue,
  ),
  ContributionItem(
    value: '20',
    label: 'Post everyday',
    surfaceColor: AppColors.contributionGreenSurface,
    valueColor: AppColors.contributionGreenValue,
  ),
  ContributionItem(
    value: '20',
    label: 'Post everyday',
    surfaceColor: AppColors.contributionPurpleSurface,
    valueColor: AppColors.contributionPurpleValue,
  ),
  ContributionItem(
    value: '1K+',
    label: 'Blood Donner',
    surfaceColor: AppColors.contributionPinkSurface,
    valueColor: AppColors.contributionPinkValue,
  ),
  ContributionItem(
    value: '20',
    label: 'Post everyday',
    surfaceColor: AppColors.contributionRedSurface,
    valueColor: AppColors.contributionRedValue,
  ),
  ContributionItem(
    value: '20',
    label: 'Post everyday',
    surfaceColor: AppColors.contributionYellowSurface,
    valueColor: AppColors.contributionYellowValue,
  ),
];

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
