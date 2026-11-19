import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/app_colors.dart';

// ---------------------------------------------------------------------------
// Top bar
// ---------------------------------------------------------------------------

/// Back arrow (+ optional centered title) with a full-width divider under it.
class AuthTopBar extends StatelessWidget {
  final String? title; // null = no title (Login / Sign Up)
  final TextStyle? titleStyle; // optional override; keeps old screens unchanged

  /// Extra options for screens without the standard divider.
  /// Defaults keep every existing screen byte-for-byte identical.
  final bool showDivider;
  final VoidCallback? onBack; // null = pop, as before

  const AuthTopBar({
    super.key,
    this.title,
    this.titleStyle,
    this.showDivider = true,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Semantics(
                    label: 'Back',
                    button: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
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
              if (title != null)
                Text(
                  title!,
                  style: titleStyle ??
                      const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                ),
            ],
          ),
        ),
        // Solid line instead of the 375 px wide SVG so it also fills
        // tablet/desktop widths. Colour matches DividerTopPages.svg exactly.
        if (showDivider)
          const SizedBox(
            width: double.infinity,
            height: 3,
            child: ColoredBox(color: AppColors.divider),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Form controls
// ---------------------------------------------------------------------------

/// Label above a text field, with error text shown under the field.
class LabeledTextField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  const LabeledTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
  });

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: color),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 15, color: AppColors.text)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.hint, fontSize: 14),
            errorText: errorText, // shows under the field only
            errorMaxLines: 5,     // password can show several lines
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            enabledBorder: _border(AppColors.fieldBorder),
            focusedBorder: _border(AppColors.primary),
            errorBorder: _border(Colors.red),
            focusedErrorBorder: _border(Colors.red),
          ),
        ),
      ],
    );
  }
}

/// Main red button, full width.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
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

  /// Box the word mark is centred inside. [BoxFit.contain] keeps the
  /// asset's own aspect ratio instead of stretching it.
  final double wordBoxWidth;

  final VoidCallback onTap;

  const _SocialButton({
    required this.iconAsset,
    required this.wordAsset,
    required this.wordBoxWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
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
    );
  }
}

/// Facebook + Google buttons side by side.
/// Actions are empty on purpose, you will add them later.
class SocialButtonsRow extends StatelessWidget {
  const SocialButtonsRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            iconAsset: 'assets/images/Icons/Facebook.svg',
            wordAsset: 'assets/images/Icons/FacebookWord.svg',
            wordBoxWidth: 84,
            onTap: () {
              // action here (Facebook login)
            },
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _SocialButton(
            iconAsset: 'assets/images/Icons/IconGoogle.svg',
            wordAsset: 'assets/images/Icons/GoogleWord.svg',
            wordBoxWidth: 52,
            onTap: () {
              // action here (Google login)
            },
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
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.hint),
          ),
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
        Text(
          question,
          style: const TextStyle(fontSize: 14, color: AppColors.text),
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: onTap,
          child: Text(
            actionLabel,
            style: const TextStyle(fontSize: 14, color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}
