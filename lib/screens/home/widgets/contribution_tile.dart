import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../home_content.dart';
import '../../../l10n/app_strings.dart';

class ContributionTile extends StatelessWidget {
  const ContributionTile({super.key, required this.item});

  final ContributionItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.contributionTileHeight,
      decoration: BoxDecoration(
        color: item.surfaceColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            item.value,
            style: AppTextStyles.contributionValue.copyWith(
              color: item.valueColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t(context, item.label),
            style: AppTextStyles.contributionLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
