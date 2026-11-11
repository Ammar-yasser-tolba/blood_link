import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/directory_listing_model.dart';

/// Card for Blood Donate Organization and Ambulance directory screens.
class DirectoryListingCard extends StatelessWidget {
  final DirectoryListingModel item;
  final VoidCallback? onActionTap;

  const DirectoryListingCard({
    super.key,
    required this.item,
    this.onActionTap,
  });

  static const Color _subText = Color(0xFF6E6B6B);
  static const Color _cardBorder = Color(0xFFE5E5E5);
  static const Color _cardShadow = Color(0x0F000000);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _cardBorder, width: 1),
        boxShadow: const [
          BoxShadow(
            color: _cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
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
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                _DetailRow(
                  icon: item.firstRowIcon,
                  text: item.firstRowText,
                ),
                const SizedBox(height: 6),
                _DetailRow(
                  icon: item.secondRowIcon,
                  text: item.secondRowText,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 112,
                  height: 36,
                  child: ElevatedButton(
                    onPressed: onActionTap ?? () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: Text(
                      item.actionLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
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
    return Row(
      children: [
        Icon(
          icon,
          size: 15,
          color: AppColors.primary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: DirectoryListingCard._subText,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
