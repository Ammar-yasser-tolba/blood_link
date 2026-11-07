import 'package:flutter/material.dart';

/// Central palette. Every colour used by the auth screens lives here.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFFFF4747); // red button / links
  static const Color fieldBorder = Color(0xFFE5E7EB);
  static const Color socialBackground = Color(0xFFF5F5F7);
  static const Color hint = Color(0xFF9CA3AF);
  static const Color text = Color(0xFF111111);
  static const Color success = Color(0xFF22C55E);           // green border
  static const Color successBackground = Color(0xFFE8F8EE); // light green fill

  // Inbox / list screens
  static const Color searchBackground = Color(0xFFF3F4F6);
  static const Color subtitle = Color(0xFF6B7280);
  static const Color divider = Color(0xFFE5E7EB);
  static const Color adminAvatarBackground = Color(0xFFFDE8E8);
  static const Color avatarPlaceholderBackground = Color(0xFFF5F5F7);

  // Work as volunteer
  static const Color volunteerRole = Color(0xFF656C7D);

  // Chat
  static const Color chatBubbleIncoming = Color(0xFFF5F5F8);
  static const Color chatBubbleOutgoing = Color(0xFF08A9E6);

  // Image placeholders (no exported assets for the new screens)
  static const Color imagePlaceholder = Color(0xFFE5E5E5);
}
