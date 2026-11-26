import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';

/// Red hero card on the Work as volunteer screen.
///
/// UI only: [onJoin] is supplied by the caller and stays empty until the
/// backend wiring task.
class VolunteerHeroCard extends StatelessWidget {
  static const String illustrationAsset =
      'assets/images/photos/Smiling Blood Donation Team Against Globe_37.png';
  static const double _illustrationAspect = 1465 / 1074;

  final VoidCallback onJoin;

  const VolunteerHeroCard({super.key, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageWidth = constraints.maxWidth * 0.36;

        return Container(
          width: double.infinity,
          height: AppDimens.heroHeight,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppDimens.cardRadius),
          ),
          child: Stack(
            children: [
              PositionedDirectional(
                end: 19,
                top: 24,
                child: SizedBox(
                  width: imageWidth,
                  child: AspectRatio(
                    aspectRatio: _illustrationAspect,
                    child: Image.asset(
                      illustrationAsset,
                      fit: BoxFit.contain,
                      semanticLabel:
                          'Smiling blood donation team against globe',
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 24, top: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.55,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t(context, 'If you wish, you can join'),
                              style: AppTextStyles.onPrimary),
                          SizedBox(height: 4),
                          Text(t(context, 'with us as volunteer'),
                              style: AppTextStyles.onPrimary),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Semantics(
                      button: true,
                      label: 'Join Now',
                      child: InkWell(
                        onTap: onJoin,
                        borderRadius:
                            BorderRadius.circular(AppDimens.fieldRadius),
                        child: SizedBox(
                          width: 94,
                          height: AppDimens.buttonHeight,
                          child: Center(
                            child: AbsorbPointer(
                              child: SizedBox(
                                width: 94,
                                height: 32,
                                child: const _JoinNowButtonVisual(),
                              ),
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
      },
    );
  }
}

/// The 32 px tall visual button; the surrounding InkWell provides the 48 px
/// tap target required for accessibility without changing the design.
class _JoinNowButtonVisual extends StatelessWidget {
  const _JoinNowButtonVisual();

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: null,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.text,
        elevation: 0,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.fieldRadius),
        ),
      ),
      child: Text(t(context, 'Join Now'), style: AppTextStyles.onPrimaryButtonLabel),
    );
  }
}
