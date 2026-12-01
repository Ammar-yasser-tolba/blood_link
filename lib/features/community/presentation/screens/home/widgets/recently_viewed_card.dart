import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../../../../../donors/presentation/widgets/blood_drop.dart';
import '../home_content.dart';
import '../../../../../../l10n/app_strings.dart';

/// "Recently Viewed" card (design 14.2): blood-drop circle with the group,
/// title + URGENT badge, a single meta line (hospital · city · time) and the
/// needed units on the end side.
class RecentlyViewedCard extends StatelessWidget {
  const RecentlyViewedCard({super.key, required this.item, this.onTap});

  final RecentlyViewedItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final List<String> metaParts = <String>[
      item.hospital,
      item.city,
      item.date,
    ].where((String s) => s.isNotEmpty).toList(growable: false);

    return Material(
      color: c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        side: BorderSide(color: c.fieldBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: BloodDrop(
                    width: 20,
                    height: 26,
                    color: c.crimson,
                    label: item.bloodGroup,
                    labelStyle: tt.labelSmall?.copyWith(
                      color: c.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            item.title,
                            style: tt.titleSmall?.copyWith(
                              color: c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item.isUrgent) ...<Widget>[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: c.badgeUrgentBg,
                              borderRadius: BorderRadius.circular(
                                BlTheme.radiusBadge,
                              ),
                            ),
                            child: Text(
                              t(context, 'URGENT'),
                              style: tt.labelSmall?.copyWith(
                                color: c.badgeUrgentFg,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (metaParts.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        metaParts.join(' · '),
                        style: tt.bodySmall?.copyWith(color: c.hint),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (item.unitsLabel.isNotEmpty) ...<Widget>[
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Text(
                      item.unitsLabel.split(' ').first,
                      style: tt.titleMedium?.copyWith(
                        color: c.crimson,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      item.unitsLabel.split(' ').skip(1).join(' '),
                      style: tt.labelSmall?.copyWith(color: c.hint),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
