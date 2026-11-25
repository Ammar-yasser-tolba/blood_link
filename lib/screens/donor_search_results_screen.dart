import 'package:flutter/material.dart';

import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../widgets/blood_request_card.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/custom_search_bar.dart';
import 'profile_details.dart';
import 'search_screen.dart';

/// Blood Search donor results — flow screen 25 ("B+" donor results).
///
/// Same layout family as [SearchResultsScreen] (flow 27) but lists donors
/// only: each card shows the donor name and phone number and opens the
/// User Profile screen.
class DonorSearchResultsScreen extends StatelessWidget {
  const DonorSearchResultsScreen({super.key});

  static const Color _black = Color(0xFF111111);
  static const Color _dividerColor = Color(0xFFF4F4F7);

  static const String _query = 'B+';

  static const List<BloodRequestModel> _donors = <BloodRequestModel>[
    BloodRequestModel(
      title: 'Cameron Williamson',
      phone: '+88 01818 121212',
      bloodType: 'B+',
    ),
    BloodRequestModel(
      title: 'Jenny Wilson',
      phone: '+88 01818 121212',
      bloodType: 'B+',
    ),
    BloodRequestModel(
      title: 'Robert Fox',
      phone: '+88 01818 121212',
      bloodType: 'B+',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
                children: [
                  CustomSearchBar(
                    query: '$_query Blood',
                    onTap: () => AppNavigator.pushReplacement(
                      context,
                      const SearchScreen(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const _ResultHeading(query: '$_query Blood'),
                  const SizedBox(height: 24),
                  for (int i = 0; i < _donors.length; i++) ...[
                    BloodRequestCard(
                      request: _donors[i],
                      onTap: () => AppNavigator.push(
                        context,
                        const ProfileDetailsScreen(),
                      ),
                    ),
                    if (i < _donors.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ),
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
    return const SizedBox(
      height: 56,
      child: Center(
        child: Text(
          'Search',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: DonorSearchResultsScreen._black,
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
          color: DonorSearchResultsScreen._black,
        ),
        children: [
          const TextSpan(
            text: 'Search Result for ',
            style: TextStyle(fontWeight: FontWeight.w400),
          ),
          TextSpan(
            text: '“$query”',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
