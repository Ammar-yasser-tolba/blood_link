import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/blood_drop.dart';
import '../home_content.dart';

class RecentlyViewedCard extends StatelessWidget {
  const RecentlyViewedCard({super.key, required this.item, this.onTap});

  final RecentlyViewedItem item;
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
          height: AppSpacing.recentCardHeight,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: AppSpacing.recentIconSize,
                  height: AppSpacing.recentIconSize,
                  decoration: BoxDecoration(
                    color: AppColors.recentIconBackground,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Center(
                    child: BloodDrop(
                      width: 28,
                      height: 34,
                      color: AppColors.primary,
                      label: item.bloodGroup,
                      labelStyle: AppTextStyles.bloodGroupLabel,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.title,
                        style: AppTextStyles.recentTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 9),
                      _MetaRow(
                        icon: Icons.local_hospital_outlined,
                        text: item.hospital,
                      ),
                      const SizedBox(height: 8),
                      _MetaRow(
                        icon: Icons.access_time_rounded,
                        text: item.date,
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

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 9),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 12, color: AppColors.primary),
          const SizedBox(width: 3),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
