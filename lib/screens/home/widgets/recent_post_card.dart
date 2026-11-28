import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../home_content.dart';

/// Compact Recent Post tile for the two-column Home grid: image on top,
/// title below (max 2 lines). Fills its grid cell — no fixed width.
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Image.asset(
                item.imageAsset,
                width: double.infinity,
                height: 84,
                fit: BoxFit.cover,
                errorBuilder:
                    (
                      BuildContext context,
                      Object error,
                      StackTrace? stack,
                    ) {
                      return Container(
                        width: double.infinity,
                        height: 84,
                        color: const Color(0xFFF4F4F7),
                        child: const Icon(
                          Icons.image_outlined,
                          color: Color(0xFF9E9E9E),
                        ),
                      );
                    },
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  item.title,
                  style: AppTextStyles.postTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
