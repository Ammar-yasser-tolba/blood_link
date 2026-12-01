import 'package:flutter/material.dart';

/// Mirrors [child] horizontally when the ambient [Directionality] is RTL.
///
/// Drop-in replacement for the repeated
/// `Transform.scale(scaleX: rtl ? -1 : 1, child: ...)` pattern used to flip
/// directional icons (arrows, back buttons) in right-to-left locales.
Widget mirrorInRtl(BuildContext context, Widget child) {
  return Transform.scale(
    scaleX: Directionality.of(context) == TextDirection.rtl ? -1 : 1,
    child: child,
  );
}
