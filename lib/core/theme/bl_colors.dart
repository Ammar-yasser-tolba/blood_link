import 'package:flutter/material.dart';

/// Blood Link redesign palette — tokens from the design-system sheet
/// (00_Design System.png). Every colour used by screens and widgets must
/// come from here via [BlColors.of]; nothing hard-codes a colour.
class BlColors extends ThemeExtension<BlColors> {
  const BlColors({
    required this.crimson,
    required this.oxblood,
    required this.amber,
    required this.teal,
    required this.blush,
    required this.danger,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.field,
    required this.fieldBorder,
    required this.ink,
    required this.inkMuted,
    required this.hint,
    required this.divider,
    required this.badgeUrgentBg,
    required this.badgeUrgentFg,
    required this.badgeOpenBg,
    required this.badgeOpenFg,
    required this.badgeVerifiedBg,
    required this.badgeVerifiedFg,
    required this.badgeExpiredBg,
    required this.badgeExpiredFg,
    required this.badgeInfoBg,
    required this.badgeInfoFg,
    required this.scrim,
    required this.imageScrim,
    required this.overlay,
    required this.onOverlay,
    required this.success,
    required this.bubbleIncoming,
    required this.bubbleOutgoing,
    required this.onPrimary,
    required this.primarySoft,
    required this.primarySoftFg,
    required this.avatarFallback,
    required this.navActive,
    required this.navInactive,
    required this.shadow,
    required this.splashTop,
    required this.splashBottom,
    required this.splashBadge,
    required this.splashTitle,
    required this.splashMuted,
  });

  // Brand (identical in both themes)
  final Color crimson;
  final Color oxblood;
  final Color amber;
  final Color teal;
  final Color blush;
  final Color danger;

  // Surfaces
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color field;
  final Color fieldBorder;

  // Text
  final Color ink;
  final Color inkMuted;
  final Color hint;
  final Color divider;
  final Color onPrimary;

  // Badges / chips
  final Color badgeUrgentBg;
  final Color badgeUrgentFg;
  final Color badgeOpenBg;
  final Color badgeOpenFg;
  final Color badgeVerifiedBg;
  final Color badgeVerifiedFg;
  final Color badgeExpiredBg;
  final Color badgeExpiredFg;
  final Color badgeInfoBg;
  final Color badgeInfoFg;

  // Misc
  final Color scrim;

  /// Bottom gradient over article/cover imagery; identical in both themes.
  final Color imageScrim;

  /// Full-screen photo viewer chrome; identical in both themes.
  final Color overlay;
  final Color onOverlay;
  final Color success;
  final Color bubbleIncoming;
  final Color bubbleOutgoing;
  final Color primarySoft;
  final Color primarySoftFg;
  final Color avatarFallback;
  final Color navActive;
  final Color navInactive;
  final Color shadow;

  // Splash (identical in both themes — branded screen)
  final Color splashTop;
  final Color splashBottom;
  final Color splashBadge;
  final Color splashTitle;
  final Color splashMuted;

  static const BlColors light = BlColors(
    crimson: Color(0xFFCB1E3E),
    oxblood: Color(0xFF7C0F24),
    amber: Color(0xFFEFA43A),
    teal: Color(0xFF0F7B72),
    blush: Color(0xFFFCE8EC),
    danger: Color(0xFFB3122F),
    background: Color(0xFFFDF6F2),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFBEFF1),
    field: Color(0xFFFFFFFF),
    fieldBorder: Color(0xFFEFDCD4),
    ink: Color(0xFF241216),
    inkMuted: Color(0xFF5E4A52),
    hint: Color(0xFF947E88),
    divider: Color(0xFFF1E2DA),
    onPrimary: Color(0xFFFFFFFF),
    badgeUrgentBg: Color(0xFFFFE9EC),
    badgeUrgentFg: Color(0xFFB3122F),
    badgeOpenBg: Color(0xFFE3F2F0),
    badgeOpenFg: Color(0xFF0F7B72),
    badgeVerifiedBg: Color(0xFFFDF0DA),
    badgeVerifiedFg: Color(0xFFB07A12),
    badgeExpiredBg: Color(0xFFF1E2DA),
    badgeExpiredFg: Color(0xFF5E4A52),
    badgeInfoBg: Color(0xFFFBEFF1),
    badgeInfoFg: Color(0xFF7C0F24),
    scrim: Color(0x74000000),
    imageScrim: Color(0xAA000000),
    overlay: Color(0xFF000000),
    onOverlay: Color(0xFFFFFFFF),
    success: Color(0xFF0F7B72),
    bubbleIncoming: Color(0xFFF5F0EE),
    bubbleOutgoing: Color(0xFFCB1E3E),
    primarySoft: Color(0xFFFBEFF1),
    primarySoftFg: Color(0xFF7C0F24),
    avatarFallback: Color(0xFFFBEFF1),
    navActive: Color(0xFFCB1E3E),
    navInactive: Color(0xFF947E88),
    shadow: Color(0x14000000),
    splashTop: Color(0xFF881127),
    splashBottom: Color(0xFF3D0511),
    splashBadge: Color(0xFFEE5970),
    splashTitle: Color(0xFFF3ECEE),
    splashMuted: Color(0xFF996B75),
  );

  static const BlColors dark = BlColors(
    crimson: Color(0xFFCB1E3E),
    oxblood: Color(0xFF7C0F24),
    amber: Color(0xFFEFA43A),
    teal: Color(0xFF2BA79E),
    blush: Color(0xFF3A1520),
    danger: Color(0xFFE0607A),
    background: Color(0xFF171011),
    surface: Color(0xFF221718),
    surfaceAlt: Color(0xFF331419),
    field: Color(0xFF221718),
    fieldBorder: Color(0xFF3A2A2E),
    ink: Color(0xFFF7EFF1),
    inkMuted: Color(0xFFD9C8CE),
    hint: Color(0xFFA98F99),
    divider: Color(0xFF332427),
    onPrimary: Color(0xFFFFFFFF),
    badgeUrgentBg: Color(0xFF3A1520),
    badgeUrgentFg: Color(0xFFE0607A),
    badgeOpenBg: Color(0xFF12312F),
    badgeOpenFg: Color(0xFF4FD1C5),
    badgeVerifiedBg: Color(0xFF33260F),
    badgeVerifiedFg: Color(0xFFE8B45A),
    badgeExpiredBg: Color(0xFF332427),
    badgeExpiredFg: Color(0xFFA98F99),
    badgeInfoBg: Color(0xFF331419),
    badgeInfoFg: Color(0xFFF3B9C4),
    scrim: Color(0x74000000),
    imageScrim: Color(0xAA000000),
    overlay: Color(0xFF000000),
    onOverlay: Color(0xFFFFFFFF),
    success: Color(0xFF4FD1C5),
    bubbleIncoming: Color(0xFF2A1C1F),
    bubbleOutgoing: Color(0xFFCB1E3E),
    primarySoft: Color(0xFF331419),
    primarySoftFg: Color(0xFFF3B9C4),
    avatarFallback: Color(0xFF331419),
    navActive: Color(0xFFCB1E3E),
    navInactive: Color(0xFFA98F99),
    shadow: Color(0x66000000),
    splashTop: Color(0xFF881127),
    splashBottom: Color(0xFF3D0511),
    splashBadge: Color(0xFFEE5970),
    splashTitle: Color(0xFFF3ECEE),
    splashMuted: Color(0xFF996B75),
  );

  static BlColors of(BuildContext context) {
    final BlColors? c = Theme.of(context).extension<BlColors>();
    assert(c != null, 'BlColors missing from ThemeData');
    return c ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  static BlColors forBrightness(Brightness b) =>
      b == Brightness.dark ? dark : light;

  @override
  BlColors copyWith() => this;

  static Color _c(Color a, Color b, double t) =>
      Color.lerp(a, b, t) ?? a;

  @override
  BlColors lerp(BlColors? other, double t) {
    if (other == null) return this;
    return BlColors(
      crimson: _c(crimson, other.crimson, t),
      oxblood: _c(oxblood, other.oxblood, t),
      amber: _c(amber, other.amber, t),
      teal: _c(teal, other.teal, t),
      blush: _c(blush, other.blush, t),
      danger: _c(danger, other.danger, t),
      background: _c(background, other.background, t),
      surface: _c(surface, other.surface, t),
      surfaceAlt: _c(surfaceAlt, other.surfaceAlt, t),
      field: _c(field, other.field, t),
      fieldBorder: _c(fieldBorder, other.fieldBorder, t),
      ink: _c(ink, other.ink, t),
      inkMuted: _c(inkMuted, other.inkMuted, t),
      hint: _c(hint, other.hint, t),
      divider: _c(divider, other.divider, t),
      badgeUrgentBg: _c(badgeUrgentBg, other.badgeUrgentBg, t),
      badgeUrgentFg: _c(badgeUrgentFg, other.badgeUrgentFg, t),
      badgeOpenBg: _c(badgeOpenBg, other.badgeOpenBg, t),
      badgeOpenFg: _c(badgeOpenFg, other.badgeOpenFg, t),
      badgeVerifiedBg: _c(badgeVerifiedBg, other.badgeVerifiedBg, t),
      badgeVerifiedFg: _c(badgeVerifiedFg, other.badgeVerifiedFg, t),
      badgeExpiredBg: _c(badgeExpiredBg, other.badgeExpiredBg, t),
      badgeExpiredFg: _c(badgeExpiredFg, other.badgeExpiredFg, t),
      badgeInfoBg: _c(badgeInfoBg, other.badgeInfoBg, t),
      badgeInfoFg: _c(badgeInfoFg, other.badgeInfoFg, t),
      scrim: _c(scrim, other.scrim, t),
      imageScrim: _c(imageScrim, other.imageScrim, t),
      overlay: _c(overlay, other.overlay, t),
      onOverlay: _c(onOverlay, other.onOverlay, t),
      success: _c(success, other.success, t),
      bubbleIncoming: _c(bubbleIncoming, other.bubbleIncoming, t),
      bubbleOutgoing: _c(bubbleOutgoing, other.bubbleOutgoing, t),
      onPrimary: _c(onPrimary, other.onPrimary, t),
      primarySoft: _c(primarySoft, other.primarySoft, t),
      primarySoftFg: _c(primarySoftFg, other.primarySoftFg, t),
      avatarFallback: _c(avatarFallback, other.avatarFallback, t),
      navActive: _c(navActive, other.navActive, t),
      navInactive: _c(navInactive, other.navInactive, t),
      shadow: _c(shadow, other.shadow, t),
      splashTop: _c(splashTop, other.splashTop, t),
      splashBottom: _c(splashBottom, other.splashBottom, t),
      splashBadge: _c(splashBadge, other.splashBadge, t),
      splashTitle: _c(splashTitle, other.splashTitle, t),
      splashMuted: _c(splashMuted, other.splashMuted, t),
    );
  }
}

/// Shorthand accessor: `context.bl.crimson`.
extension BlColorsContext on BuildContext {
  BlColors get bl => BlColors.of(this);
}
