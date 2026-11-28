import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';

/// Reusable bordered list card used by several design screens.
/// Defaults match the Tags screen; callers can override the height/radius.
class LabeledListCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double height;
  final double radius;

  const LabeledListCard({
    super.key,
    required this.title,
    this.subtitle,
    this.height = AppDimens.tagCardHeight,
    this.radius = AppDimens.tagCardRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      // Adaptive height: [height] is the MINIMUM — the card grows if the
      // text needs more room (fixes the 1px tag-row overflow).
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsetsDirectional.only(
        start: 16,
        end: 16,
        top: 20,
        bottom: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.fieldBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.listTitle,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 12),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.listSubtitle,
            ),
          ],
        ],
      ),
    );
  }
}
