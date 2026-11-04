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
}
