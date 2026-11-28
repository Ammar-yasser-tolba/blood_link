import 'package:flutter/material.dart';

import '../../core/theme/bl_colors.dart';
import '../../l10n/app_strings.dart';

/// One bottom-navigation destination.
class BlNavItem {
  const BlNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Themed bottom navigation bar with optional per-item badges.
/// Used by the root screens (Home / Search / More).
class BlBottomNavBar extends StatelessWidget {
  const BlBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.badges = const <int, int>{},
  });

  final List<BlNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// itemIndex -> badge count (0 hides the badge).
  final Map<int, int> badges;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: items[i],
                    active: i == currentIndex,
                    badge: badges[i] ?? 0,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.active,
    required this.badge,
    required this.onTap,
  });

  final BlNavItem item;
  final bool active;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final Color color = active ? c.navActive : c.navInactive;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Badge(
            isLabelVisible: badge > 0,
            label: Text(
              badge > 99 ? '99+' : '$badge',
              style: const TextStyle(fontSize: 9, color: Colors.white),
            ),
            backgroundColor: c.crimson,
            child: Icon(
              active ? item.activeIcon : item.icon,
              size: 24,
              color: color,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            t(context, item.label),
            style: tt.labelSmall?.copyWith(
              color: color,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
