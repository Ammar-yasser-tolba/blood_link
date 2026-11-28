import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../navigation/app_navigator.dart';
import '../screens/home/home_screen.dart';
import '../screens/more_screen.dart';
import '../screens/search_screen.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const CustomBottomNavBar({
    super.key,
    this.currentIndex = 1,
    this.onTap,
  });

  static const Color _primaryRed = Color(0xFFFF4747);
  static const Color _inactiveColor = Color(0xFF2C364D);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _buildNavItem(
                index: 0,
                icon: Icons.home_outlined,
                label: 'Home',
                size: 26,
              ),
              _buildNavItem(
                index: 1,
                icon: Icons.search,
                label: 'Search',
                size: 26,
              ),
              _buildNavItem(
                index: 2,
                icon: Icons.grid_view_rounded,
                label: 'More',
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required double size,
  }) {
    final bool isActive = currentIndex == index;
    return Expanded(
      child: Builder(
        builder: (context) => InkWell(
          onTap: () {
            if (onTap != null) {
              onTap!(index);
              return;
            }
            if (index == currentIndex) return;
            // Bottom navigation goes to 14.2 Home, 24 Search, 29 More.
            if (index == 0) {
              AppNavigator.pushReplacementThemed(
                context,
                const HomeScreen(),
              );
            } else if (index == 1) {
              AppNavigator.pushReplacementThemed(
                context,
                const SearchScreen(),
              );
            } else if (index == 2) {
              AppNavigator.pushReplacementThemed(
                context,
                const MoreScreen(),
              );
            }
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: size,
                color: isActive ? _primaryRed : _inactiveColor,
              ),
              const SizedBox(height: 4),
              Text(
                t(context, label),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                  color: isActive ? _primaryRed : _inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
