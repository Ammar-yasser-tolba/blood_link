import 'package:flutter/material.dart';

import '../navigation/app_navigator.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/custom_search_bar.dart';
import '../widgets/empty_state_view.dart';
import 'search_screen.dart';
import '../l10n/app_strings.dart';

class SearchEmptyScreen extends StatelessWidget {
  const SearchEmptyScreen({super.key, this.query = 'B++ Blood'});

  /// The query that produced no results; shown in the bar and heading.
  final String query;

  static const Color _black = Color(0xFF111111);
  static const Color _dividerColor = Color(0xFFF4F4F7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Header(),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 19, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomSearchBar(
                    query: query,
                    // Tapping the bar returns to Search (24) to edit.
                    onTap: () => AppNavigator.pushReplacement(
                      context,
                      const SearchScreen(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _ResultHeading(query: query),
                ],
              ),
            ),
            Expanded(
              child: EmptyStateView(message: t(context, 'Sorry nothing found')),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNavBar(currentIndex: 1),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Center(
        child: Text(
          t(context, 'Search'),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: SearchEmptyScreen._black,
          ),
        ),
      ),
    );
  }
}

class _ResultHeading extends StatelessWidget {
  final String query;

  const _ResultHeading({required this.query});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: const TextStyle(
          fontSize: 16,
          color: SearchEmptyScreen._black,
        ),
        children: [
          TextSpan(
            text: '${t(context, 'Search Result for')} ',
            style: TextStyle(fontWeight: FontWeight.w400),
          ),
          TextSpan(
            text: '\u201C$query\u201D',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
