import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';

/// Branded article cover: SVG covers live in assets/blog; raster assets
/// also supported. Falls back to the surface color if decoding fails.
class BlogCoverImage extends StatelessWidget {
  const BlogCoverImage({super.key, required this.asset, this.fit});

  final String asset;
  final BoxFit? fit;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final Widget image = asset.endsWith('.svg')
        ? SvgPicture.asset(
            asset,
            fit: fit ?? BoxFit.cover,
            placeholderBuilder: (_) =>
                Container(color: c.surfaceAlt),
          )
        : Image.asset(
            asset,
            fit: fit ?? BoxFit.cover,
            errorBuilder: (_, _, _) => Container(color: c.surfaceAlt),
          );
    return image;
  }
}

/// Featured blog card: branded cover image with title/date overlay.
class BlogFeaturedCard extends StatelessWidget {
  final String title;
  final String date;
  final String imageAsset;
  final VoidCallback? onTap;

  const BlogFeaturedCard({
    super.key,
    required this.title,
    required this.date,
    required this.imageAsset,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              children: [
                Positioned.fill(
                  child: BlogCoverImage(asset: imageAsset),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, c.imageScrim],
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 16,
                  end: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: tt.titleMedium?.copyWith(
                          color: c.onOverlay,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        date,
                        style: tt.bodySmall?.copyWith(
                          color: c.onOverlay.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One article row: cover thumbnail plus title/date text column.
class BlogArticleRow extends StatelessWidget {
  final String title;
  final String date;
  final String imageAsset;
  final VoidCallback? onTap;

  const BlogArticleRow({
    super.key,
    required this.title,
    required this.date,
    required this.imageAsset,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(BlTheme.radiusField),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(BlTheme.radiusField),
                child: SizedBox(
                  width: 96,
                  height: 72,
                  child: BlogCoverImage(asset: imageAsset),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: tt.titleSmall?.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      date,
                      style: tt.bodySmall?.copyWith(color: c.hint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
