import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../l10n/app_strings.dart';

class HomePromoBanner extends StatelessWidget {
  const HomePromoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double artWidth = (constraints.maxWidth * 0.493).clamp(
          125.0,
          160.0,
        );
        final double artHeight = artWidth * 95 / 160;

        return Container(
          height: AppSpacing.bannerHeight,
          decoration: BoxDecoration(
            color: AppColors.bannerBackground,
            borderRadius: BorderRadius.circular(AppSpacing.bannerRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: <Widget>[
              PositionedDirectional(
                end: 5,
                top: 14,
                child: Image.asset(
                  'assets/images/banner_illustration.png',
                  width: artWidth,
                  height: artHeight,
                  fit: BoxFit.fill,
                  errorBuilder:
                      (
                        BuildContext context,
                        Object error,
                        StackTrace? stack,
                      ) {
                        return const SizedBox.shrink();
                      },
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 21, top: 19),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t(context, 'Save a life\nGive Blood'),
                      style: AppTextStyles.bannerTitle,
                    ),
                    const SizedBox(height: 15),
                    const Row(
                      children: <Widget>[
                        _BannerDot(color: AppColors.primary),
                        SizedBox(width: 8),
                        _BannerDot(color: AppColors.bannerDotInactive),
                        SizedBox(width: 8),
                        _BannerDot(color: AppColors.bannerDotInactive),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BannerDot extends StatelessWidget {
  const _BannerDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
