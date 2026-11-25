import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';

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
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimens.blogCardRadius),
      child: GestureDetector(
        onTap: onTap,
        child: AspectRatio(
        aspectRatio: AppDimens.blogFeaturedAspect,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: 'Featured article image placeholder',
                child: Container(
                  color: const Color(0xFFE5E5E5),
                  child: const Center(
                    child: Icon(
                      Icons.image_outlined,
                      size: 48,
                      color: Color(0xFFB0B0B0),
                    ),
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xAA000000)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.listTitle.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    date,
                    style: AppTextStyles.listSubtitle.copyWith(
                      color: Colors.white70,
                    ),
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
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
      height: AppDimens.blogRowHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: AppDimens.blogThumbWidth,
            child: AspectRatio(
              aspectRatio: AppDimens.blogThumbAspect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDimens.blogCardRadius),
                child: Semantics(
                  label: 'Article image placeholder',
                  child: Container(
                    color: AppColors.imagePlaceholder,
                    child: const Center(
                      child: Icon(
                        Icons.image_outlined,
                        size: 32,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.listTitle,
                ),
                const SizedBox(height: 12),
                Text(
                  date,
                  style: AppTextStyles.listSubtitle,
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}
