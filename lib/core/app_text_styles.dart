import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Shared text styles for the app's list / feedback surfaces.
///
/// Auth screens keep their own inline styles so their visual design is
/// untouched.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle pageTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 18,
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

  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: AppColors.text,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontSize: 14,
    color: AppColors.subtitle,
  );

  // Work as volunteer
  static const TextStyle onPrimary = TextStyle(
    fontSize: 14,
    color: Colors.white,
  );

  static const TextStyle volunteerRole = TextStyle(
    fontSize: 12,
    color: AppColors.volunteerRole,
  );

  static const TextStyle buttonLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  // Chat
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

  // Tags / FAQ / Blog / Settings lists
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
