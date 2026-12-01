import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';

/// Red hero card on the Work as volunteer screen.
///
/// UI only: [onJoin] is supplied by the caller.
class VolunteerHeroCard extends StatelessWidget {
  static const String illustrationAsset =
      'assets/images/photos/Smiling Blood Donation Team Against Globe_37.png';
  static const double _illustrationAspect = 1465 / 1074;

  final VoidCallback onJoin;

  const VolunteerHeroCard({super.key, required this.onJoin});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Below ~300dp the 36% illustration collides with the text
        // column — hide it rather than overlap.
        final bool showImage = constraints.maxWidth >= 300;
        final imageWidth = constraints.maxWidth * 0.36;

        return Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 180),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: c.crimson,
            borderRadius: BorderRadius.circular(BlTheme.radiusCard),
          ),
          child: Stack(
            children: <Widget>[
              if (showImage)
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
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.broken_image_outlined,
                        color: c.onPrimary,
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
                  children: <Widget>[
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth * 0.55,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            t(context, 'If you wish, you can join'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(
                              color: c.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            t(context, 'with us as volunteer'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(
                              color: c.onPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      button: true,
                      label: 'Join Now',
                      child: Material(
                        color: c.surface,
                        borderRadius:
                            BorderRadius.circular(BlTheme.radiusButton),
                        child: InkWell(
                          onTap: onJoin,
                          borderRadius:
                              BorderRadius.circular(BlTheme.radiusButton),
                          child: Container(
                            constraints:
                                const BoxConstraints(minHeight: 44),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            child: Text(
                              t(context, 'Join Now'),
                              style: tt.labelLarge?.copyWith(
                                color: c.oxblood,
                                fontWeight: FontWeight.w800,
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
