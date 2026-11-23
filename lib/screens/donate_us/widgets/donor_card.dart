import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// One donor row on the Donate Us screen.
///
/// The avatar is a placeholder because the design's photo assets are not in
/// the repository. Tapping is reserved for the later wiring task.
class DonorCard extends StatelessWidget {
  const DonorCard({
    super.key,
    required this.name,
    required this.phone,
    this.onTap,
  });

  final String name;
  final String phone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$name, $phone',
      child: InkResponse(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.donateDonorCardHeight,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
                bottom: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                _DonorAvatar(name: name),
                const SizedBox(width: AppSpacing.donateDonorTextGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Align(
                        alignment: AlignmentDirectional.center,
                        child: Text(
                          name,
                          style: AppTextStyles.donorName,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        phone,
                        style: AppTextStyles.donorPhone,
                        textAlign: TextAlign.start,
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

class _DonorAvatar extends StatelessWidget {
  const _DonorAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.donateDonorAvatarSize,
      height: AppSpacing.donateDonorAvatarSize,
      decoration: BoxDecoration(
        color: AppColors.donorAvatarBackground,
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.person,
        size: 34,
        color: AppColors.navInactiveIcon,
        semanticLabel: '$name avatar placeholder',
      ),
    );
  }
}
