import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';

/// One volunteer card: circular photo placeholder, name and role.
///
/// No volunteer photo assets exist in the project, so the design's photos are
/// represented by a neutral placeholder (see docs/specs/37_work_as_volunteer.md).
class VolunteerTile extends StatelessWidget {
  final String name;
  final String role;

  const VolunteerTile({
    super.key,
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: AppDimens.volunteerRowHeight,
      padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimens.cardRadius),
        border: Border.all(color: AppColors.fieldBorder, width: 1),
      ),
      child: Row(
        children: [
          Semantics(
            label: '$name photo placeholder',
            child: CircleAvatar(
              radius: AppDimens.volunteerAvatarSize / 2,
              backgroundColor: AppColors.avatarPlaceholderBackground,
              child: const Icon(
                Icons.person_outline,
                size: 28,
                color: AppColors.hint,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: AppDimens.volunteerTextColumnWidth,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.conversationTitle.copyWith(
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  role,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.volunteerRoleStyle,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
