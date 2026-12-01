import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../home_content.dart';
import '../../../../../../l10n/app_strings.dart';

/// One "Our Contribution" tile: big count over a small label on a tinted
/// surface. The tint comes from [ContributionTone] so both themes work.
class ContributionTile extends StatelessWidget {
  const ContributionTile({super.key, required this.item, this.onTap});

  final ContributionItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final Color bg;
    final Color fg;
    switch (item.tone) {
      case ContributionTone.donors:
        bg = c.badgeOpenBg;
        fg = c.badgeOpenFg;
      case ContributionTone.requests:
        bg = c.primarySoft;
        fg = c.primarySoftFg;
      case ContributionTone.urgent:
        bg = c.badgeUrgentBg;
        fg = c.badgeUrgentFg;
      case ContributionTone.users:
        bg = c.badgeVerifiedBg;
        fg = c.badgeVerifiedFg;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                item.value,
                style: tt.titleLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                t(context, item.label),
                style: tt.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
