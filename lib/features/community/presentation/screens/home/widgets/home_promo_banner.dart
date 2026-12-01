import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../../../../../../l10n/app_strings.dart';

/// Crimson promo banner (design 14.2): "EVERY DROP COUNTS" eyebrow,
/// "Donate Blood, Save Lives" headline and a white "Donate Now" pill that
/// opens donor registration.
class HomePromoBanner extends StatelessWidget {
  const HomePromoBanner({super.key, this.onDonateNow});

  /// Real action behind "Donate Now" — opens Create Donor Blood.
  final VoidCallback? onDonateNow;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.crimson,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t(context, 'EVERY DROP COUNTS'),
                  style: tt.labelSmall?.copyWith(
                    color: c.onPrimary.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t(context, 'Donate Blood, Save Lives'),
                  style: tt.titleLarge?.copyWith(
                    color: c.onPrimary,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Material(
                    color: c.onPrimary,
                    borderRadius:
                        BorderRadius.circular(BlTheme.radiusButton),
                    child: InkWell(
                      borderRadius:
                          BorderRadius.circular(BlTheme.radiusButton),
                      onTap: onDonateNow,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              t(context, 'Donate Now'),
                              style: tt.labelLarge?.copyWith(
                                color: c.crimson,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Directionality.of(context) ==
                                      TextDirection.rtl
                                  ? Icons.arrow_back_ios_new_rounded
                                  : Icons.arrow_forward_ios_rounded,
                              size: 14,
                              color: c.crimson,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
