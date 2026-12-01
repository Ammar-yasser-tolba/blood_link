import 'package:flutter/material.dart';

import '../../features/community/presentation/screens/home/home_screen.dart';
import '../../features/community/presentation/screens/more_screen.dart';
import '../../features/community/presentation/screens/search_screen.dart';
import 'app_navigator.dart';

/// Bottom-nav tab switch shared by EVERY screen that renders
/// [HomeBottomNav] (Home / Search / More pill). Uses replacement
/// navigation so tabs never stack duplicates and the system back button
/// returns to the screen before the tab switch, not a duplicate tab.
///
/// index: 0 = Home, 1 = Search, 2 = More.
void goToHomeTab(BuildContext context, int index) {
  final Widget screen = switch (index) {
    0 => const HomeScreen(),
    2 => const MoreScreen(),
    _ => const SearchScreen(),
  };
  AppNavigator.pushReplacement(context, screen);
}
