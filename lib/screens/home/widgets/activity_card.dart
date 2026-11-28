import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/blood_activity_icon.dart';
import '../home_content.dart';
import '../../../l10n/app_strings.dart';

class ActivityCard extends StatelessWidget {
  const ActivityCard({super.key, required this.item, this.onTap});

  final ActivityItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBackground,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: AppSpacing.activityCardHeight,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 10),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: item.iconWidth,
                  height: 34,
                  child: BloodActivityIcon(
                    artwork: item.artwork,
                    width: item.iconWidth,
                    height: item.artwork == ActivityArtwork.createPost
                        ? 32
                        : 34,
                  ),
                ),
                SizedBox(width: item.iconGap),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        t(context, item.title),
                        style: AppTextStyles.activityTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t(context, item.subtitle),
                        style: AppTextStyles.activitySubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
