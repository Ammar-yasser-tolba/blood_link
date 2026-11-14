import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../home_content.dart';

class RecentPostCard extends StatelessWidget {
  const RecentPostCard({super.key, required this.item, this.onTap});

  final RecentPostItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBackground,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: AppSpacing.postCardWidth,
          height: AppSpacing.postCardHeight,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    item.imageAsset,
                    width: 112,
                    height: 80,
                    fit: item.imageFit,
                    errorBuilder:
                        (
                          BuildContext context,
                          Object error,
                          StackTrace? stack,
                        ) {
                          return Container(
                            width: 112,
                            height: 80,
                            color: AppColors.contributionRedSurface,
                            child: const Icon(
                              Icons.image_outlined,
                              color: AppColors.primary,
                            ),
                          );
                        },
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: AppTextStyles.postTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
