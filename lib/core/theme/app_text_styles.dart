import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography tokens.
///
/// The design file did not ship a font file. DM Sans was selected after
/// comparing the rendered glyph widths against the screenshots; every style
/// pins the variable-font weight so the rendering stays consistent.
abstract final class AppTextStyles {
  static const String fontFamily = 'DMSans';

  static TextStyle _style(
    double size,
    FontWeight weight, {
    double? height,
    Color? color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      fontVariations: <FontVariation>[
        FontVariation('wght', weight.value.toDouble()),
      ],
      height: height,
      color: color ?? AppColors.textPrimary,
      letterSpacing: letterSpacing,
    );
  }

  static final TextStyle userName = _style(
    18,
    FontWeight.w600,
    height: 22 / 18,
    letterSpacing: -0.2,
  );

  static final TextStyle userSubtitle = _style(
    12,
    FontWeight.w400,
    height: 16 / 12,
    letterSpacing: -0.2,
  );

  static final TextStyle searchInput = _style(
    14,
    FontWeight.w400,
    height: 20 / 14,
    letterSpacing: -0.25,
  );

  static final TextStyle searchHint = searchInput.copyWith(
    color: AppColors.hintSecondary,
  );

  static final TextStyle bannerTitle = _style(
    19,
    FontWeight.w700,
    height: 30 / 19,
  );

  static final TextStyle sectionTitle = _style(
    15,
    FontWeight.w700,
    height: 20 / 15,
    letterSpacing: 0.2,
  );

  static final TextStyle activityTitle = _style(
    14,
    FontWeight.w500,
    height: 17 / 14,
    letterSpacing: -0.1,
  );

  static final TextStyle activitySubtitle = _style(
    12,
    FontWeight.w400,
    height: 16 / 12,
    color: AppColors.textSecondary,
    letterSpacing: -0.1,
  );

  static final TextStyle bloodGroupLabel = _style(
    11,
    FontWeight.w600,
    height: 1,
    color: Colors.white,
  );

  static final TextStyle recentTitle = _style(
    14,
    FontWeight.w500,
    height: 18 / 14,
    letterSpacing: -0.2,
  );

  static final TextStyle meta = _style(
    12,
    FontWeight.w400,
    height: 18 / 12,
    color: AppColors.textMuted,
  );

  static final TextStyle contributionValue = _style(
    20,
    FontWeight.w700,
    height: 24 / 20,
    letterSpacing: -0.2,
  );

  static final TextStyle contributionLabel = _style(
    12,
    FontWeight.w400,
    height: 16 / 12,
    color: AppColors.textMuted,
    letterSpacing: -0.2,
  );

  static final TextStyle postTitle = _style(
    12,
    FontWeight.w400,
    height: 18 / 12,
    letterSpacing: -0.1,
  );

  static final TextStyle navLabel = _style(
    10,
    FontWeight.w500,
    height: 12 / 10,
  );

  // Profile setup
  static final TextStyle screenTitle = _style(
    24,
    FontWeight.w700,
    height: 30 / 24,
    letterSpacing: -0.3,
  );

  static final TextStyle screenSubtitle = _style(
    14,
    FontWeight.w400,
    height: 22 / 14,
    color: AppColors.profileSubtitle,
    letterSpacing: -0.1,
  );

  static final TextStyle profileSectionTitle = _style(
    18,
    FontWeight.w600,
    height: 23 / 18,
    letterSpacing: -0.2,
  );

  static final TextStyle formLabel = _style(
    14,
    FontWeight.w500,
    height: 20 / 14,
    letterSpacing: -0.1,
  );

  static final TextStyle fieldText = _style(
    14,
    FontWeight.w400,
    height: 20 / 14,
    letterSpacing: -0.1,
  );

  static final TextStyle fieldHint = fieldText.copyWith(
    color: AppColors.hintSecondary,
  );

  static final TextStyle skipLabel = _style(
    14,
    FontWeight.w400,
    height: 20 / 14,
    color: AppColors.profileSubtitle,
    letterSpacing: -0.1,
  );

  static final TextStyle primaryButton = _style(
    14,
    FontWeight.w500,
    height: 20 / 14,
    color: Colors.white,
  );

  static final TextStyle ageLabel = _style(
    13,
    FontWeight.w400,
    height: 18 / 13,
    letterSpacing: -0.1,
  );

  static final TextStyle uploadCaption = _style(
    12,
    FontWeight.w400,
    height: 18 / 12,
    letterSpacing: -0.1,
  );

  // Donate Us
  static final TextStyle donateTitle = _style(
    20,
    FontWeight.w700,
    color: AppColors.donateText,
    height: 24 / 20,
  );

  static final TextStyle donateCardBody = _style(
    14,
    FontWeight.w400,
    color: Colors.white,
    height: 20 / 14,
  );

  static final TextStyle donateSectionTitle = _style(
    16,
    FontWeight.w700,
    color: AppColors.donateText,
    height: 20 / 16,
  );

  static final TextStyle donorName = _style(
    16,
    FontWeight.w600,
    color: AppColors.donateText,
    height: 20 / 16,
  );

  static final TextStyle donorPhone = _style(
    14,
    FontWeight.w400,
    color: AppColors.navInactiveIcon,
    height: 18 / 14,
  );

  // Country
  static final TextStyle countryTitle = _style(
    18,
    FontWeight.w600,
    color: Colors.black,
    height: 22 / 18,
  );

  static final TextStyle countryOption = _style(
    14,
    FontWeight.w400,
    color: Colors.black,
    height: 20 / 14,
  );

  static final TextStyle countrySearchText = _style(
    14,
    FontWeight.w400,
    color: AppColors.text,
    height: 20 / 14,
  );

  // Settings / confirmation dialog
  static final TextStyle settingsTitle = _style(
    18,
    FontWeight.w600,
    height: 22 / 18,
  );

  static final TextStyle settingsRowLabel = _style(
    14,
    FontWeight.w400,
    height: 20 / 14,
  );

  static final TextStyle dialogTitle = _style(
    16,
    FontWeight.w600,
    height: 20 / 16,
  );

  static final TextStyle dialogMessage = _style(
    14,
    FontWeight.w400,
    color: AppColors.profileSubtitle,
    height: 20 / 14,
  );

  static final TextStyle dialogButton =
      primaryButton.copyWith(color: AppColors.primary);
}
