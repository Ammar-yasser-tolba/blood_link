import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../l10n/app_strings.dart';

class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({super.key, this.selectedIndex = 0, this.onItemSelected});

  final int selectedIndex;
  final ValueChanged<int>? onItemSelected;

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      height: AppSpacing.bottomNavHeight + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.background,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          _NavItem(
            label: 'Home',
            selected: selectedIndex == 0,
            onTap: () => onItemSelected?.call(0),
            icon: const Icon(Icons.home_rounded, size: 26),
          ),
          _NavItem(
            label: 'Search',
            selected: selectedIndex == 1,
            onTap: () => onItemSelected?.call(1),
            icon: const Icon(Icons.search_rounded, size: 26),
          ),
          _NavItem(
            label: 'More',
            selected: selectedIndex == 2,
            onTap: () => onItemSelected?.call(2),
            icon: const _MoreIcon(),
          ),
        ],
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
    final Color color = selected
        ? AppColors.navActive
        : AppColors.navInactiveLabel;
    final Color iconColor = selected
        ? AppColors.navActive
        : AppColors.navInactiveIcon;

    return Expanded(
      child: InkResponse(
        onTap: onTap,
        radius: 34,
        child: Column(
          children: <Widget>[
            const SizedBox(height: 8),
            SizedBox(
              width: 26,
              height: 26,
              child: IconTheme(
                data: IconThemeData(color: iconColor),
                child: icon,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              t(context, label),
              style: AppTextStyles.navLabel.copyWith(color: color),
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
        color: IconTheme.of(context).color ?? AppColors.navInactiveIcon,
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
