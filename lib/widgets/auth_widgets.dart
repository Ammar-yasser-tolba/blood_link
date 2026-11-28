import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';

// ---------------------------------------------------------------------------
// Top bar
// ---------------------------------------------------------------------------

/// Back arrow (+ optional centered title) with a full-width divider under it.
class AuthTopBar extends StatelessWidget {
  final String? title; // null = no title (Login / Sign Up)

  /// The design reference uses a 1px hairline; the auth screens keep the
  /// original 3px rule unless a different height is passed.
  final double dividerHeight;
  final Color dividerColor;

  /// Height of the bar content above the divider. The auth/profile screens
  /// keep 56; Profile Details uses 71 for a 72 px total bar.
  final double height;

  /// Optional override for screens whose title color/size differs from the
  /// shared auth style. Old usages keep `AppTextStyles.topBarTitle`.
  final TextStyle? titleStyle;

  /// Screens without a previous step (e.g. Search) hide the back arrow.
  /// Old usages keep the arrow.
  final bool showBackButton;

  /// Some content screens hide the divider completely.
  final bool showDivider;

  /// Optional override for the back action; null keeps the default pop.
  final VoidCallback? onBack;

  /// Optional widget shown at the start edge next to the back button
  /// (e.g. the other participant's avatar on the Chat screen).
  final Widget? avatar;

  const AuthTopBar({
    super.key,
    this.title,
    this.dividerHeight = 3,
    this.dividerColor = AppColors.fieldBorder,
    this.height = 56,
    this.titleStyle,
    this.showBackButton = true,
    this.showDivider = true,
    this.onBack,
    this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (showBackButton)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Semantics(
                      button: true,
                      label: 'Back',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: onBack ?? () => Navigator.of(context).maybePop(),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          // The arrow asset does not auto-mirror — flip it
                          // horizontally in RTL so back points the right way.
                          child: Transform.scale(
                            scaleX: Directionality.of(context) ==
                                    TextDirection.rtl
                                ? -1
                                : 1,
                            alignment: Alignment.center,
                            child: SvgPicture.asset(
                              'assets/images/Icons/ArrowBack.svg',
                              width: 24,
                              height: 24,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (avatar != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 56),
                    child: avatar!,
                  ),
                ),
              if (title != null)
                Text(title!, style: titleStyle ?? AppTextStyles.topBarTitle),
            ],
          ),
        ),
        if (showDivider)
          Container(
            width: double.infinity,
            height: dividerHeight,
            color: dividerColor,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Form controls
// ---------------------------------------------------------------------------

/// Label above a text field, with error text shown under the field.
class LabeledTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  /// Compact 40px field used by the profile setup design.
  final bool compact;
  final double borderRadius;

  /// Optional trailing widget (e.g. the calendar icon on the date field).
  final Widget? suffixIcon;

  /// Read-only fields (date pickers) do not open the keyboard.
  final bool readOnly;

  /// Called when the field is tapped. Works with [readOnly] too.
  final VoidCallback? onTap;

  /// Optional style overrides for designs whose labels/hints differ from the
  /// auth and profile styles. Old usages keep their original appearance.
  final TextStyle? labelStyle;
  final TextStyle? hintStyle;
  final TextStyle? valueStyle;
  final double? fieldHeight;
  final Color? borderColor;
  final double? labelGap;

  /// Extra padding around the compact field's tap area (visual size unchanged).
  final EdgeInsetsGeometry tapPadding;

  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  const LabeledTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.compact = false,
    this.borderRadius = 6,
    this.suffixIcon,
    this.readOnly = false,
    this.onTap,
    this.labelStyle,
    this.hintStyle,
    this.valueStyle,
    this.fieldHeight,
    this.borderColor,
    this.labelGap,
    this.tapPadding = EdgeInsets.zero,
    this.textInputAction,
    this.autofillHints,
  });

  @override
  State<LabeledTextField> createState() => _LabeledTextFieldState();
}

class _LabeledTextFieldState extends State<LabeledTextField> {
  late final FocusNode _focusNode;
  bool _passwordVisible = false;

  /// Password fields start obscured; the eye icon toggles visibility.
  bool get _obscured => widget.obscureText && !_passwordVisible;

  Widget? get _effectiveSuffix {
    if (widget.suffixIcon != null) return widget.suffixIcon;
    if (!widget.obscureText) return null;
    return IconButton(
      icon: Icon(
        _passwordVisible ? Icons.visibility_off : Icons.visibility,
        size: 20,
        color: AppColors.hint,
      ),
      tooltip: _passwordVisible ? 'Hide password' : 'Show password',
      onPressed: () => setState(() => _passwordVisible = !_passwordVisible),
    );
  }

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  void _onFocusChanged() => setState(() {});

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(widget.borderRadius),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    final labelStyle = widget.labelStyle ??
        (widget.compact
            ? AppTextStyles.fieldLabel
            : const TextStyle(fontSize: 15, color: AppColors.text));
    final hintStyle = widget.hintStyle ??
        (widget.compact
            ? AppTextStyles.fieldHint
            : const TextStyle(color: AppColors.hint, fontSize: 14));
    final normalBorder = widget.borderColor ?? AppColors.fieldBorder;
    final label = Text(widget.label, style: labelStyle);

    if (widget.compact) {
      final hasError = widget.errorText != null;
      final borderColor = hasError
          ? AppColors.error
          : _focusNode.hasFocus
          ? AppColors.primary
          : normalBorder;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          SizedBox(height: widget.labelGap ?? AppSizes.profileLabelGap),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              if (!widget.readOnly) _focusNode.requestFocus();
              widget.onTap?.call();
            },
            child: Padding(
              padding: widget.tapPadding,
              child: Container(
                height: widget.fieldHeight ?? AppSizes.profileFieldHeight,
                padding: EdgeInsets.only(
                  left: 14,
                  right: _effectiveSuffix == null ? 14 : 4,
                ),
                alignment: AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: IgnorePointer(
                        ignoring: widget.readOnly,
                        child: TextField(
                          focusNode: _focusNode,
                          controller: widget.controller,
                          readOnly: widget.readOnly,
                          obscureText: _obscured,
                          keyboardType: widget.keyboardType,
                          textInputAction: widget.textInputAction,
                          autofillHints: widget.autofillHints,
                          inputFormatters: widget.inputFormatters,
                          onChanged: widget.onChanged,
                          textAlignVertical: TextAlignVertical.center,
                          style: widget.valueStyle ?? AppTextStyles.fieldValue,
                          decoration: InputDecoration(
                            hintText: widget.hint,
                            hintStyle: hintStyle,
                            isCollapsed: true,
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    if (_effectiveSuffix != null) ...[
                      _effectiveSuffix!,
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: 4),
            Text(
              widget.errorText!,
              style: AppTextStyles.errorText,
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The existing auth screens use a 15px label and 12px side padding;
        // only the compact profile variant follows the 14px profile design.
        Text(
          widget.label,
          style: labelStyle,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.controller,
          readOnly: widget.readOnly,
          onTap: widget.onTap,
          obscureText: _obscured,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          inputFormatters: widget.inputFormatters,
          onChanged: widget.onChanged,
          textAlignVertical: TextAlignVertical.center,
          style: widget.valueStyle ?? AppTextStyles.fieldValue,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: hintStyle,
            suffixIcon: _effectiveSuffix,
            errorText: widget.errorText, // shows under the field only
            errorMaxLines: 5, // password can show several lines
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
            enabledBorder: _border(normalBorder),
            focusedBorder: _border(AppColors.primary),
            errorBorder: _border(AppColors.error),
            focusedErrorBorder: _border(AppColors.error),
          ),
        ),
      ],
    );
  }
}

/// Main red button, full width. Passing a null [onPressed] shows the pale
/// disabled style used by the profile setup design.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double borderRadius;

  /// Keeps the pale disabled appearance while [onPressed] stays tappable.
  /// Used for a CTA whose destination screen is not built yet.
  final bool keepDisabledStyle;

  /// When true the button shows a spinner and ignores taps.
  final bool loading;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 48,
    this.borderRadius = 6,
    this.keepDisabledStyle = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: keepDisabledStyle
              ? AppColors.primaryDisabled
              : AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primaryDisabled,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(label, style: AppTextStyles.buttonLabel),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Social logins
// ---------------------------------------------------------------------------

/// One social button: brand icon and word mark sitting side by side.
class _SocialButton extends StatelessWidget {
  final String iconAsset;
  final String wordAsset;
  final String semanticLabel;

  /// Box the word mark is centred inside. [BoxFit.contain] keeps the
  /// asset's own aspect ratio instead of stretching it.
  final double wordBoxWidth;

  final VoidCallback onTap;

  const _SocialButton({
    required this.iconAsset,
    required this.wordAsset,
    required this.semanticLabel,
    required this.wordBoxWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: AppColors.socialBackground,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SvgPicture.asset(iconAsset, width: 20, height: 20),
                const SizedBox(width: 8),
                SizedBox(
                  width: wordBoxWidth,
                  height: 14,
                  child: SvgPicture.asset(wordAsset, fit: BoxFit.contain),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Facebook + Google buttons side by side.
/// Social sign-in providers are not configured in Firebase yet, so taps show
/// an informational message instead of failing silently.
class SocialButtonsRow extends StatelessWidget {
  const SocialButtonsRow({super.key});

  static void _socialLoginUnavailable(BuildContext context, String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t(context, '$provider login is not available yet'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            iconAsset: 'assets/images/Icons/Facebook.svg',
            wordAsset: 'assets/images/Icons/FacebookWord.svg',
            semanticLabel: 'Facebook',
            wordBoxWidth: 84,
            onTap: () => _socialLoginUnavailable(context, 'Facebook'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _SocialButton(
            iconAsset: 'assets/images/Icons/IconGoogle.svg',
            wordAsset: 'assets/images/Icons/GoogleWord.svg',
            semanticLabel: 'Google',
            wordBoxWidth: 52,
            onTap: () => _socialLoginUnavailable(context, 'Google'),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared layout pieces
// ---------------------------------------------------------------------------

/// `──── label ────` divider, sits between the form and the social buttons.
/// Was duplicated verbatim in the Login and Sign Up screens.
class OrDivider extends StatelessWidget {
  final String label;

  const OrDivider(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.fieldBorder)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(label, style: AppTextStyles.orDivider),
        ),
        const Expanded(child: Divider(color: AppColors.fieldBorder)),
      ],
    );
  }
}

/// Centered `question  action` row at the bottom of the auth screens.
/// Was duplicated in the Login, Sign Up and Verification Code screens.
class BottomLinkRow extends StatelessWidget {
  final String question;
  final String actionLabel;
  final VoidCallback onTap;

  const BottomLinkRow({
    super.key,
    required this.question,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(question, style: AppTextStyles.link),
        const SizedBox(width: 4),
        InkWell(
          onTap: onTap,
          child: Text(actionLabel, style: AppTextStyles.linkAction),
        ),
      ],
    );
  }
}
