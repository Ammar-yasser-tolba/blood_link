import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';

/// Featured blog card: rounded image placeholder with title/date overlay.
/// No exported image asset exists for this screen, so the image is a semantic
/// placeholder.
class BlogFeaturedCard extends StatelessWidget {
  final String title;
  final String date;
  final VoidCallback? onTap;

  const BlogFeaturedCard({
    super.key,
    required this.title,
    required this.date,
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
                  child: Semantics(
                    label: 'Featured article image placeholder',
                    child: Container(
                      color: c.surfaceAlt,
                      child: Center(
                        child: Icon(
                          Icons.image_outlined,
                          size: 48,
                          color: c.hint,
                        ),
                      ),
                    ),
                  ),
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

/// One article row: thumbnail placeholder plus title/date text column.
class BlogArticleRow extends StatelessWidget {
  final String title;
  final String date;
  final VoidCallback? onTap;

  const BlogArticleRow({
    super.key,
    required this.title,
    required this.date,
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
                child: Semantics(
                  label: 'Article image placeholder',
                  child: Container(
                    width: 96,
                    height: 72,
                    color: c.surfaceAlt,
                    child: Icon(
                      Icons.image_outlined,
                      size: 28,
                      color: c.hint,
                    ),
                  ),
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
