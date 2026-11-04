import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Central text styles. Screens and shared widgets should use these instead of
/// redefining the same font sizes and weights.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle screenTitle = TextStyle(
    fontSize: 24,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    color: AppColors.text,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    color: AppColors.text,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    height: 1.43,
    letterSpacing: 0,
    color: AppColors.text,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontSize: 14,
    height: 1.43,
    letterSpacing: 0,
    color: AppColors.hint,
  );

  /// Darker muted body used by the profile "About" paragraph.
  static const TextStyle bodyMutedDark = TextStyle(
    fontSize: 14,
    height: 1.43,
    letterSpacing: 0,
    color: AppColors.profilePlaceholder,
  );

  /// Small muted metadata under a profile ad title.
  static const TextStyle profileMeta = TextStyle(
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.profilePlaceholder,
  );

  /// Small action label (Chat Now / Call).
  static const TextStyle profileAction = TextStyle(
    fontSize: 14,
    height: 1.43,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  /// Profile details tab label.
  static const TextStyle profileTab = TextStyle(
    fontSize: 14,
    height: 1.43,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: AppColors.text,
  );

  static const TextStyle fieldLabel = TextStyle(
    fontSize: 14,
    height: 1.43,
    letterSpacing: 0,
    color: AppColors.text,
  );

  static const TextStyle fieldHint = TextStyle(
    fontSize: 14,
    height: 1.43,
    letterSpacing: 0,
    color: AppColors.profilePlaceholder,
  );

  static const TextStyle fieldValue = TextStyle(
    fontSize: 14,
    height: 1.43,
    letterSpacing: 0,
    color: AppColors.text,
  );

  /// Small helper text, e.g. the upload size note under a file box.
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.text,
  );

  /// Message shown under an invalid field.
  static const TextStyle errorText = TextStyle(
    fontSize: 12,
    color: AppColors.error,
  );

  static const TextStyle buttonLabel = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: Colors.white,
  );

  static const TextStyle topBarTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: AppColors.text,
  );

  static const TextStyle orDivider = TextStyle(
    fontSize: 13,
    letterSpacing: 0,
    color: AppColors.hint,
  );

  static const TextStyle link = TextStyle(
    fontSize: 14,
    letterSpacing: 0,
    color: AppColors.text,
  );

  static const TextStyle linkAction = TextStyle(
    fontSize: 14,
    letterSpacing: 0,
    color: AppColors.primary,
  );

  // Blood Donar screen -------------------------------------------------------

  /// "Select place" label in the donor-list header.
  static const TextStyle listHeader = TextStyle(
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.text,
  );

  /// Selected place next to the red map pin.
  static const TextStyle listHeaderValue = TextStyle(
    fontSize: 16,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.primary,
  );

  /// Donor name inside a donor card.
  static const TextStyle donorName = TextStyle(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.text,
  );

  /// Donor phone number under the name.
  static const TextStyle donorPhone = TextStyle(
    fontSize: 13,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.text,
  );

  /// "B+ Blood" label on the floating filter pill.
  static const TextStyle filterLabel = TextStyle(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.primary,
  );

  // Notification screen ------------------------------------------------------

  static const TextStyle notificationTopBarTitle = TextStyle(
    fontSize: 18,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: AppColors.notificationText,
  );

  static const TextStyle notificationSection = TextStyle(
    fontSize: 14,
    height: 1.43,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.profilePlaceholder,
  );

  static const TextStyle notificationTitle = TextStyle(
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.notificationText,
  );

  static const TextStyle notificationSubtitle = TextStyle(
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.notificationSubtitle,
  );

  static const TextStyle notificationTime = TextStyle(
    fontSize: 11,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.hint,
  );

  // Inbox screen ---------------------------------------------------------------

  /// Right-aligned timestamp on Inbox chat rows.
  static const TextStyle inboxTime = TextStyle(
    fontSize: 11,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.inboxTimestamp,
  );

  /// Search placeholder inside the Inbox search field.
  static const TextStyle inboxSearchHint = TextStyle(
    fontSize: 14,
    height: 1.43,
    letterSpacing: 0,
    color: AppColors.hint,
  );

  // Create Request screen -----------------------------------------------------

  static const TextStyle formLabel = TextStyle(
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.ink,
  );

  static const TextStyle formHint = TextStyle(
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.formHint,
  );

  static const TextStyle formValue = TextStyle(
    fontSize: 12,
    height: 1.4,
    letterSpacing: 0,
    color: AppColors.ink,
  );

  // Search screen -------------------------------------------------------------

  static const TextStyle searchSectionTitle = TextStyle(
    fontSize: 16,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: AppColors.ink,
  );

  static const TextStyle searchFieldHint = TextStyle(
    fontSize: 13,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.hint,
  );

  static const TextStyle searchTagLabel = TextStyle(
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.primary,
  );

  static const TextStyle searchCardTitle = TextStyle(
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    color: AppColors.ink,
  );

  static const TextStyle searchCardMeta = TextStyle(
    fontSize: 11,
    height: 1.3,
    letterSpacing: 0,
    color: AppColors.notificationSubtitle,
  );

  static const TextStyle searchPhone = TextStyle(
    fontSize: 11,
    height: 1.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    color: AppColors.primary,
  );

  static const TextStyle searchNavLabel = TextStyle(
    fontSize: 10,
    height: 1.2,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
  );

  // Inbox / content-screen styles (kept alongside the shared auth styles) ----

  static const TextStyle pageTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  static const TextStyle listSectionTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  static const TextStyle listBodyMuted = TextStyle(
    fontSize: 14,
    color: AppColors.subtitle,
  );

  static const TextStyle onPrimary = TextStyle(
    fontSize: 14,
    color: Colors.white,
  );

  static const TextStyle onPrimaryButtonLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  static const TextStyle conversationTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  static const TextStyle conversationSubtitle = TextStyle(
    fontSize: 13,
    color: AppColors.subtitle,
  );

  static const TextStyle conversationTime = TextStyle(
    fontSize: 12,
    color: AppColors.hint,
  );

  static const TextStyle searchHint = TextStyle(
    fontSize: 15,
    color: AppColors.hint,
  );

  static const TextStyle volunteerRoleStyle = TextStyle(
    fontSize: 12,
    color: AppColors.volunteerRole,
  );

  static const TextStyle chatMessage = TextStyle(
    fontSize: 12,
    color: AppColors.text,
  );

  static const TextStyle chatMessageOutgoing = TextStyle(
    fontSize: 12,
    color: Colors.white,
  );

  static const TextStyle chatHint = TextStyle(
    fontSize: 13,
    color: AppColors.subtitle,
  );

  static const TextStyle listTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  static const TextStyle listSubtitle = TextStyle(
    fontSize: 12,
    color: AppColors.subtitle,
  );

  static const TextStyle faqAnswer = TextStyle(
    fontSize: 12,
    color: AppColors.text,
    height: 1.5,
  );
}
