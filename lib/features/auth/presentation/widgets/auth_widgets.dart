import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';

/// Google sign-in button (full width). Facebook was removed — it requires a
/// Meta developer app; Google works through Firebase Auth directly.
/// [onTap] runs the real Google sign-in flow; [busy] shows a spinner.
class SocialButtonsRow extends StatelessWidget {
  const SocialButtonsRow({super.key, this.onTap, this.busy = false});

  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Semantics(
      button: true,
      label: 'Google',
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusButton),
        child: InkWell(
          borderRadius: BorderRadius.circular(BlTheme.radiusButton),
          onTap: busy ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            child: busy
                ? const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      SvgPicture.asset(
                          'assets/images/Icons/IconGoogle.svg',
                          width: 20,
                          height: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Google',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(color: c.ink),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
