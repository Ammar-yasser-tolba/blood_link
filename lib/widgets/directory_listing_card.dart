import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';
import '../models/directory_listing_model.dart';
import 'bl/bl_button.dart';

/// Card for Blood Donate Organization and Ambulance directory screens.
class DirectoryListingCard extends StatelessWidget {
  final DirectoryListingModel item;
  final VoidCallback? onActionTap;

  const DirectoryListingCard({
    super.key,
    required this.item,
    this.onActionTap,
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
                BlButton(
                  label: item.actionLabel,
                  height: 36,
                  onPressed: onActionTap,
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
