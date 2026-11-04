import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';

/// One card on the Tag detail screen: large heart, title and two metadata rows.
/// The small icons use built-in Material icons because no exported assets exist.
class TagDetailCard extends StatelessWidget {
  final String title;
  final String hospital;
  final String date;

  const TagDetailCard({
    super.key,
    required this.title,
    required this.hospital,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: AppDimens.tagDetailCardHeight,
      padding: const EdgeInsetsDirectional.only(start: 19, end: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimens.tagCardRadius),
        border: Border.all(color: AppColors.fieldBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite,
            size: AppDimens.tagDetailHeartSize,
            color: AppColors.primary,
          ),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.listTitle,
                ),
                const SizedBox(height: 8),
                _MetaRow(icon: Icons.local_hospital, text: hospital),
                const SizedBox(height: 6),
                _MetaRow(icon: Icons.calendar_today, text: date),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: AppDimens.tagDetailMetaIconSize,
          height: AppDimens.tagDetailMetaIconSize,
          child: Icon(icon, size: AppDimens.tagDetailMetaIconSize, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.listSubtitle,
          ),
        ),
      ],
    );
  }
}
