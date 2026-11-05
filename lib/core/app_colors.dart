import 'package:flutter/material.dart';

/// Central palette shared by the auth and home/profile screens.
class AppColors {
  AppColors._();

  // Auth palette
  static const Color primary = Color(0xFFFF4747); // red button / links
  static const Color donateText = Color(0xFF000000);
  static const Color donorAvatarBackground = Color(0xFFF6F6F6);
  static const Color fieldBorder = Color(0xFFE5E7EB);
  static const Color socialBackground = Color(0xFFF5F5F7);
  static const Color hint = Color(0xFF9CA3AF);
  static const Color text = Color(0xFF111111);
  static const Color success = Color(0xFF22C55E);           // green border
  static const Color successBackground = Color(0xFFE8F8EE); // light green fill

  // Home / profile palette
  static const Color background = Color(0xFFFFFFFF);

  // Header
  static const Color headerBackground = Color(0xFFFFF6EE);
  static const Color headerRing = Color(0xFFFFFCFA);

  // Brand
  static const Color primaryBorder = Color(0xFFFF2D2D);
  static const Color navActive = Color(0xFFFF3434);

  // Text
  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF7D8492);
  static const Color textMuted = Color(0xFF6E7383);
  static const Color hintSecondary = Color(0xFF8F8F8F);

  // Surfaces
  static const Color border = Color(0xFFE5E5E5);
  static const Color cardBackground = Color(0xFFFCFCFD);
  static const Color bannerBackground = Color(0xFFFFF5F5);
  static const Color recentIconBackground = Color(0xFFFFF6F6);

  // Profile setup
  static const Color profileDivider = Color(0xFFF4F4F7);
  static const Color profileAvatarSurface = Color(0xFFFFEDED);
  static const Color profileDisabledButton = Color(0xFFFFDADA);
  static const Color profileUploadBorder = Color(0xFFDEDDDD);
  static const Color profileSubtitle = Color(0xFF4A4A4A);
  static const Color profileUploadIcon = Color(0xFF9A9A9A);

  // Banner pagination
  static const Color bannerDotInactive = Color(0xFF95D5EF);

  // Bottom navigation
  static const Color navInactiveIcon = Color(0xFF384257);
  static const Color navInactiveLabel = Color(0xFF6E7685);

  // Contribution tiles
  static const Color contributionBlueSurface = Color(0xFFECF7FE);
  static const Color contributionBlueValue = Color(0xFF4FB9F9);
  static const Color contributionGreenSurface = Color(0xFFECFCF3);
  static const Color contributionGreenValue = Color(0xFF51E497);
  static const Color contributionPurpleSurface = Color(0xFFEFEFFE);
  static const Color contributionPurpleValue = Color(0xFF7472FC);
  static const Color contributionPinkSurface = Color(0xFFFDEFFD);
  static const Color contributionPinkValue = Color(0xFFF478EE);
  static const Color contributionRedSurface = Color(0xFFFEF0F0);
  static const Color contributionRedValue = Color(0xFFF77474);
  static const Color contributionYellowSurface = Color(0xFFFEF8EB);
  static const Color contributionYellowValue = Color(0xFFFAC74D);

  // Country
  static const Color countrySearchSurface = Color(0xFFF5F5F8);
  static const Color countrySearchEdge = Color(0xFFF4F4F8);
  static const Color countryListDivider = Color(0xFFE2E2E2);
  static const Color countryButtonTopEdge = Color(0xFFFFFAFA);
  static const Color countryButtonBottomEdge = Color(0xFFFF3A3A);

  // Settings / confirmation dialog
  static const Color dialogScrim = Color(0x74000000); // ~45% black over white
}
