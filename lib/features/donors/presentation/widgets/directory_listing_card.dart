import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/directory_listing_model.dart';
import '../../../../core/widgets/bl/bl_button.dart';

/// Card for Blood Donate Organization and Ambulance directory screens.
class DirectoryListingCard extends StatelessWidget {
  final DirectoryListingModel item;
  final VoidCallback? onActionTap;

  /// Opens the entry's location in Google Maps (coordinates, or a
  /// name + governorate search when coordinates are missing).
  final VoidCallback? onMapTap;

  const DirectoryListingCard({
    super.key,
    required this.item,
    this.onActionTap,
    this.onMapTap,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        border: Border.all(color: c.divider, width: 1),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(BlTheme.radiusField),
            child: Image.asset(
              item.imageAsset,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              // A missing/renamed asset must degrade to an empty tile,
              // not throw and take down the whole directory.
              errorBuilder: (context, error, stackTrace) => Container(
                width: 56,
                height: 56,
                color: context.bl.avatarFallback,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                _DetailRow(
                  icon: item.firstRowIcon,
                  text: item.firstRowText,
                ),
                const SizedBox(height: 4),
                _DetailRow(
                  icon: item.secondRowIcon,
                  text: item.secondRowText,
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: BlButton(
                        label: item.actionLabel,
                        height: 36,
                        onPressed: onActionTap,
                      ),
                    ),
                    if (onMapTap != null) ...<Widget>[
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: t(context, 'Open in Maps'),
                        child: IconButton(
                          onPressed: onMapTap,
                          icon: Icon(
                            Icons.place_outlined,
                            size: 22,
                            color: c.crimson,
                          ),
                          tooltip: t(context, 'Open in Maps'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _DetailRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 15, color: c.crimson),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: tt.bodySmall?.copyWith(color: c.inkMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
