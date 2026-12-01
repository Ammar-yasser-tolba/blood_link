import 'package:flutter/material.dart';

import 'bl_colors.dart';

/// Blood Link redesign themes — built entirely from the design-system
/// tokens in [BlColors]. Screens must never define their own colours.
abstract final class BlTheme {
  static const double radiusCard = 16;
  static const double radiusField = 12;
  static const double radiusButton = 12;
  static const double radiusChip = 20;
  static const double radiusBadge = 6;

  static ThemeData light() => _build(BlColors.light, Brightness.light);

  static ThemeData dark() => _build(BlColors.dark, Brightness.dark);

  static ThemeData _build(BlColors c, Brightness brightness) {
    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: c.crimson,
      onPrimary: c.onPrimary,
      secondary: c.oxblood,
      onSecondary: c.onPrimary,
      error: c.danger,
      onError: c.onPrimary,
      surface: c.surface,
      onSurface: c.ink,
      surfaceContainerHighest: c.surfaceAlt,
      outline: c.fieldBorder,
      outlineVariant: c.divider,
      shadow: c.shadow,
      scrim: c.scrim,
      inverseSurface: c.ink,
      onInverseSurface: c.background,
      inversePrimary: c.crimson,
      surfaceTint: Colors.transparent,
    );

    final TextTheme text = _textTheme(c);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.divider,
      splashFactory: InkRipple.splashFactory,
      extensions: <ThemeExtension<dynamic>>[c],
      fontFamily: 'DMSans',
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
        titleTextStyle: text.titleMedium?.copyWith(color: c.ink),
        contentTextStyle: text.bodyMedium?.copyWith(color: c.inkMuted),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.background),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusField),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.field,
        hintStyle: text.bodyMedium?.copyWith(color: c.hint),
        labelStyle: text.bodyMedium?.copyWith(color: c.hint),
        prefixIconColor: c.hint,
        suffixIconColor: c.hint,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: c.fieldBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: c.fieldBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: c.crimson, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: c.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusField),
          borderSide: BorderSide(color: c.danger, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.crimson,
          foregroundColor: c.onPrimary,
          disabledBackgroundColor: c.crimson.withValues(alpha: 0.35),
          disabledForegroundColor: c.onPrimary.withValues(alpha: 0.7),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.oxblood,
          side: BorderSide(color: c.oxblood),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.crimson,
          textStyle: text.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.crimson,
          foregroundColor: c.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primarySoft,
        labelStyle: text.labelMedium?.copyWith(color: c.ink),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: c.crimson),
        side: BorderSide(color: c.fieldBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusChip),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.crimson
              : c.hint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.crimson.withValues(alpha: 0.35)
              : c.fieldBorder,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.crimson
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(c.onPrimary),
        side: BorderSide(color: c.fieldBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? c.crimson
              : c.hint,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.crimson,
        linearTrackColor: c.fieldBorder,
        circularTrackColor: c.fieldBorder,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: c.field,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
        ),
        textStyle: text.bodyMedium?.copyWith(color: c.ink),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: c.surface,
        selectedItemColor: c.navActive,
        unselectedItemColor: c.navInactive,
        selectedLabelStyle: text.labelSmall?.copyWith(color: c.navActive),
        unselectedLabelStyle:
            text.labelSmall?.copyWith(color: c.navInactive),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.primarySoft,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? text.labelSmall?.copyWith(color: c.crimson)
              : text.labelSmall?.copyWith(color: c.navInactive),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? IconThemeData(color: c.crimson)
              : IconThemeData(color: c.navInactive),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.crimson,
        unselectedLabelColor: c.inkMuted,
        indicatorColor: c.crimson,
        dividerColor: c.divider,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: c.crimson,
        headerForegroundColor: c.onPrimary,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.surface,
        hourMinuteColor: c.surfaceAlt,
        dayPeriodColor: c.surfaceAlt,
        dialHandColor: c.crimson,
        dialBackgroundColor: c.surfaceAlt,
        hourMinuteTextColor: c.ink,
        dayPeriodTextColor: c.ink,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        backgroundColor: c.surface,
        collapsedBackgroundColor: c.surface,
        iconColor: c.inkMuted,
        textColor: c.ink,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.inkMuted,
        textColor: c.ink,
        subtitleTextStyle: text.bodySmall?.copyWith(color: c.hint),
      ),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.crimson,
        selectionColor: c.crimson.withValues(alpha: 0.18),
        selectionHandleColor: c.crimson,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text.labelSmall?.copyWith(color: c.background),
      ),
    );
  }

  static TextTheme _textTheme(BlColors c) {
    TextStyle s(
      double size,
      FontWeight w,
      Color color, {
      double? height,
      double? letterSpacing,
    }) =>
        TextStyle(
          fontFamily: 'DMSans',
          fontSize: size,
          fontWeight: w,
          height: height,
          letterSpacing: letterSpacing,
          color: color,
        );

    return TextTheme(
      // Display 40 (design: Instrument Serif — DMSans stands in per rules).
      // height 1.3: Arabic glyphs at 32px overflow a 1.15 line box and
      // visually collide with the lines below.
      displaySmall: s(32, FontWeight.w800, c.ink, height: 1.3),
      // Heading 21/800
      headlineMedium: s(21, FontWeight.w800, c.ink, height: 1.25),
      headlineSmall: s(18, FontWeight.w700, c.ink, height: 1.3),
      titleLarge: s(18, FontWeight.w700, c.ink, height: 1.3),
      titleMedium: s(16, FontWeight.w700, c.ink, height: 1.35),
      titleSmall: s(14, FontWeight.w700, c.ink, height: 1.35),
      // Body 14 regular / 1.55 meta 12 w500 / label 10.5
      bodyLarge: s(16, FontWeight.w400, c.ink, height: 1.5),
      bodyMedium: s(14, FontWeight.w400, c.ink, height: 1.55),
      bodySmall: s(12, FontWeight.w500, c.inkMuted, height: 1.4),
      // Base color is ink, NOT onPrimary — labelLarge is reused as a text
      // style on light surfaces; every colored use overrides via copyWith.
      labelLarge: s(14, FontWeight.w700, c.ink, height: 1.3),
      labelMedium: s(12, FontWeight.w600, c.ink, height: 1.3),
      labelSmall: s(10.5, FontWeight.w600, c.inkMuted, height: 1.3),
    );
  }
}
