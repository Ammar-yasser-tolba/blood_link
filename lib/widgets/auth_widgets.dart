import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';
import '../l10n/app_strings.dart';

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
    final BlColors c = context.bl;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusButton),
        child: InkWell(
          borderRadius: BorderRadius.circular(BlTheme.radiusButton),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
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
