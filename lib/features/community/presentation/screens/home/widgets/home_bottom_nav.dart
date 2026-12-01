import 'package:flutter/material.dart';

import '../../../../../../core/theme/bl_colors.dart';
import '../../../../../../core/theme/bl_theme.dart';
import '../../../../../../l10n/app_strings.dart';

/// Floating pill bottom navigation (design 14.2): Home / Search / More.
///
/// Rendered inside `bottomNavigationBar`; pair with `extendBody: true` on the
/// host Scaffold so list content scrolls beneath the transparent margins.
/// The active item's icon sits inside a soft tinted pill.
class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({super.key, this.selectedIndex = 0, this.onItemSelected});

  final int selectedIndex;
  final ValueChanged<int>? onItemSelected;

  /// Approximate on-screen height of the pill (without the bottom inset),
  /// used by hosts that need bottom scroll clearance.
  static const double pillHeight = 72;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        bottomInset > 0 ? bottomInset : 12,
      ),
      child: Container(
        height: pillHeight,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(36),
          border: Border.all(color: c.divider),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: c.shadow,
              blurRadius: 24,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            _NavItem(
              label: 'Home',
              selected: selectedIndex == 0,
              onTap: () => onItemSelected?.call(0),
              icon: const Icon(Icons.home_rounded, size: 24),
            ),
            _NavItem(
              label: 'Search',
              selected: selectedIndex == 1,
              onTap: () => onItemSelected?.call(1),
              icon: const Icon(Icons.search_rounded, size: 24),
            ),
            _NavItem(
              label: 'More',
              selected: selectedIndex == 2,
              onTap: () => onItemSelected?.call(2),
              icon: const _MoreIcon(),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final Color color = selected ? c.crimson : c.navInactive;

    return Expanded(
      child: InkResponse(
        onTap: onTap,
        radius: 34,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 44,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? c.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(BlTheme.radiusChip),
              ),
              child: Center(
                child: IconTheme(
                  data: IconThemeData(color: color),
                  child: icon,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              t(context, label),
              style: tt.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreIcon extends StatelessWidget {
  const _MoreIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(22, 22),
      painter: _MoreIconPainter(
        color: IconTheme.of(context).color ?? context.bl.navInactive,
      ),
    );
  }
}

class _MoreIconPainter extends CustomPainter {
  const _MoreIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    const double dot = 9;
    const double gap = 4;
    final double startX = (size.width - (dot * 2 + gap)) / 2;
    final double startY = (size.height - (dot * 2 + gap)) / 2;

    for (int row = 0; row < 2; row++) {
      for (int column = 0; column < 2; column++) {
        canvas.drawCircle(
          Offset(
            startX + dot / 2 + column * (dot + gap),
            startY + dot / 2 + row * (dot + gap),
          ),
          dot / 2,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MoreIconPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
