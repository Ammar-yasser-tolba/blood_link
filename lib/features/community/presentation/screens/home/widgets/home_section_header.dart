import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/widgets/rtl_helpers.dart';
import '../../../../../../l10n/app_strings.dart';

/// Section title row used across Home: bold ink title on the start side and
/// an optional crimson "See all >" action on the end side.
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.onSeeAll,
    this.seeAllLabel,
  });

  final String title;

  /// Optional trailing action (e.g. opens the full list).
  final VoidCallback? onSeeAll;

  /// Defaults to 'See All'; pass e.g. 'See all' or 'View more'.
  final String? seeAllLabel;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            t(context, title),
            style: tt.titleMedium?.copyWith(
              color: c.ink,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (onSeeAll != null)
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 4,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    t(context, seeAllLabel ?? 'See All'),
                    style: tt.labelMedium?.copyWith(
                      color: c.crimson,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  mirrorInRtl(
                    context,
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: c.crimson,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
