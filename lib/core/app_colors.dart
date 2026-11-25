import 'package:flutter/material.dart';

/// Central palette shared by every screen.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFFFF4747); // red button / links

  /// Exact black used by notification titles and Create Request form text.
  static const Color ink = Color(0xFF000000);

  /// Darker red used by small profile icons, the outlined Call button and the
  /// active profile tab underline.
  static const Color accent = Color(0xFFFF2D2D);

  static const Color fieldBorder = Color(0xFFE5E7EB);
  static const Color socialBackground = Color(0xFFF5F5F7);
  static const Color hint = Color(0xFF9CA3AF);
  static const Color text = Color(0xFF111111);
  static const Color success = Color(0xFF22C55E); // green border
  static const Color successBackground = Color(0xFFE8F8EE); // light green fill

  // Inbox / list screens (added alongside the shared palette)
  static const Color searchBackground = Color(0xFFF3F4F6);
  static const Color subtitle = Color(0xFF6B7280);
  static const Color adminAvatarBackground = Color(0xFFFDE8E8);
  static const Color avatarPlaceholderBackground = Color(0xFFF5F5F7);

  // Work as volunteer
  static const Color volunteerRole = Color(0xFF656C7D);

  // Chat
  static const Color chatBubbleIncoming = Color(0xFFF5F5F8);
  static const Color chatBubbleOutgoing = Color(0xFF08A9E6);

  // Image placeholders (no exported assets for the new screens)
  static const Color imagePlaceholder = Color(0xFFE5E5E5);

  /// Validation error text and input borders.
  static const Color error = Color(0xFFF44336);

  /// Hairline used between the top bar and the page header.
  static const Color divider = Color(0xFFF4F4F7);

  /// Dashed outline of the profile-photo upload area.
  static const Color uploadBorder = Color(0xFFE0E0E9);

  /// 20% tint of [primary] - disabled primary button (profile setup).
  static const Color primaryDisabled = Color(0xFFFFDADA);

  /// 10% tint of [primary] - circular profile avatar background.
  static const Color primaryWash = Color(0xFFFFEDED);

  /// Placeholder/selected text inside the profile setup fields.
  static const Color profilePlaceholder = Color(0xFF757575);

  /// Small trailing icons inside inputs (dropdown arrow).
  static const Color iconMuted = Color(0xFF828282);

  /// Body background of the profile details screen.
  static const Color profileBodyBackground = Color(0xFFFCFCFD);

  /// Soft ambient shadow under the profile details card.
  static const Color cardShadow = Color(0x0A000000);

  // Social brand colors (profile details).
  static const Color facebook = Color(0xFF1877F2);
  static const Color twitter = Color(0xFF1DA1F2);
  static const Color telegram = Color(0xFF0088CC);
  static const Color linkedin = Color(0xFF0077B5);

  // Notification screen ------------------------------------------------------

  /// Exact black used by the notification titles and top-bar title.
  /// Alias of [ink], kept for the existing notification styles.
  static const Color notificationText = ink;

  /// Filled notification badge colors from the design.
  static const Color notificationGreen = Color(0xFF2CC485);
  static const Color notificationRed = Color(0xFFF45152);
  static const Color notificationBlue = Color(0xFF1778F2);

  /// Slate subtitle/metadata color used by the notification rows.
  static const Color notificationSubtitle = Color(0xFF717887);

  // Inbox screen ---------------------------------------------------------------

  /// Fill of the Inbox search field.
  static const Color inboxSearchBackground = Color(0xFFF5F5F8);

  /// Hairline under the Inbox top bar.
  static const Color inboxDivider = Color(0xFFEBEBEB);

  /// Gray timestamp at the right of Inbox chat rows.
  static const Color inboxTimestamp = Color(0xFF858585);

  /// Small blue dot shown after a chat name (meaning unclear in the design).
  static const Color inboxBadgeBlue = Color(0xFF08A9E6);

  // Create Request screen -----------------------------------------------------

  /// Neutral field outline used by the Create Request form.
  static const Color formBorder = Color(0xFFE5E5E5);

  /// Warm gray used by the Create Request placeholders.
  static const Color formHint = Color(0xFF9B9999);

  // Search screen -------------------------------------------------------------

  /// Pale red fill of the recommended tags.
  static const Color searchTagBackground = Color(0xFFFFF0F0);

  /// Very light outline of the Search field.
  static const Color searchFieldBorder = Color(0xFFF4F4F8);

  /// Gray used by the inactive bottom-navigation items.
  static const Color searchNavInactive = Color(0xFF757C8B);

  // Backdated screens palette -------------------------------------------------

  static const Color donateText = Color(0xFF000000);
  static const Color donorAvatarBackground = Color(0xFFF6F6F6);
  static const Color background = Color(0xFFFFFFFF);
  static const Color headerBackground = Color(0xFFFFF6EE);
  static const Color headerRing = Color(0xFFFFFCFA);
  static const Color primaryBorder = Color(0xFFFF2D2D);
  static const Color navActive = Color(0xFFFF3434);
  static const Color textPrimary = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF7D8492);
  static const Color textMuted = Color(0xFF6E7383);
  static const Color hintSecondary = Color(0xFF8F8F8F);
  static const Color border = Color(0xFFE5E5E5);
  static const Color cardBackground = Color(0xFFFCFCFD);
  static const Color bannerBackground = Color(0xFFFFF5F5);
  static const Color recentIconBackground = Color(0xFFFFF6F6);
  static const Color profileDivider = Color(0xFFF4F4F7);
  static const Color profileAvatarSurface = Color(0xFFFFEDED);
  static const Color profileDisabledButton = Color(0xFFFFDADA);
  static const Color profileUploadBorder = Color(0xFFDEDDDD);
  static const Color profileSubtitle = Color(0xFF4A4A4A);
  static const Color profileUploadIcon = Color(0xFF9A9A9A);
  static const Color bannerDotInactive = Color(0xFF95D5EF);
  static const Color navInactiveIcon = Color(0xFF384257);
  static const Color navInactiveLabel = Color(0xFF6E7685);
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
  static const Color countrySearchSurface = Color(0xFFF5F5F8);
  static const Color countrySearchEdge = Color(0xFFF4F4F8);
  static const Color countryListDivider = Color(0xFFE2E2E2);
  static const Color countryButtonTopEdge = Color(0xFFFFFAFA);
  static const Color countryButtonBottomEdge = Color(0xFFFF3A3A);
  static const Color dialogScrim = Color(0x74000000); // ~45% black over white
}
