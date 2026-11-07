/// Shared spacing / sizing tokens.
///
/// Kept as plain constants so they can be used in `const` constructors.
class AppDimens {
  AppDimens._();

  // Spacing
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  // Components
  static const double screenPadding = 20;
  static const double buttonHeight = 48;
  static const double fieldRadius = 6;
  static const double searchRadius = 22;
  static const double searchHeight = 48; // design ~44; raised to 48 for tap target

  // Conversation list
  static const double avatarSize = 50;
  static const double conversationGap = 16;
  static const double conversationVerticalPadding = 13;
  static const double badgeSize = 18;

  // Work as volunteer
  static const double cardRadius = 14;
  static const double heroHeight = 128;
  static const double volunteerAvatarSize = 56;
  static const double volunteerRowHeight = 87;
  static const double volunteerTextColumnWidth = 138;

  // Chat
  static const double chatBubbleRadius = 12;
  static const double chatBubbleMaxWidth = 222;
  static const double chatAvatarSize = 40;
  static const double chatAvatarGap = 14;
  static const double composerHeight = 48;
  static const double composerRadius = 12;
  static const double sendButtonSize = 18;

  // Tags
  static const double tagCardHeight = 72;
  static const double tagCardRadius = 12;

  // Tag detail
  static const double tagDetailCardHeight = 104;
  static const double tagDetailCardGap = 12;
  static const double tagDetailHeartSize = 34;
  static const double tagDetailMetaIconSize = 14;

  // Blog
  static const double blogSearchHeight = 40;
  static const double blogSearchRadius = 20;
  static const double blogSearchIconSize = 18;
  static const double blogCardRadius = 12;
  static const double blogFeaturedAspect = 334 / 180;
  static const double blogThumbWidth = 140;
  static const double blogThumbAspect = 140 / 136;
  static const double blogRowHeight = 136;

  // Settings
  static const double settingsRowHeight = 48;
  static const double settingsRowGap = 16;
  static const double settingsIconSize = 32;
  static const double settingsAccentSize = 14;
}
