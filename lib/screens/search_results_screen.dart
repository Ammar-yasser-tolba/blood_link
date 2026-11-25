import 'package:flutter/material.dart';

import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../widgets/blood_request_card.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/custom_search_bar.dart';
import 'post_details_screen.dart';
import 'profile_details.dart';
import 'search_screen.dart';

class SearchResultsScreen extends StatelessWidget {
  const SearchResultsScreen({super.key});

  static const Color _black = Color(0xFF111111);
  static const Color _dividerColor = Color(0xFFF4F4F7);

  static const List<BloodRequestModel> _entries = [
    BloodRequestModel(
      title: 'Emergency B+ Blood Needed',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
    ),
    BloodRequestModel(
      title: 'Emergency B+ Blood Needed',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
    ),
    BloodRequestModel(
      title: 'Emergency B+ Blood Needed',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
    ),
    BloodRequestModel(
      title: 'Cameron Williamson',
      phone: '+88 01818 121212',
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
                    query: 'B+ Blood',
                    onTap: () => AppNavigator.pushReplacement(
                      context,
                      const SearchScreen(),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const _ResultHeading(query: 'B+ Blood'),
                  const SizedBox(height: 24),
                  for (int i = 0; i < _entries.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final BloodRequestModel entry = _entries[i];
                        // Flow: request card -> Post Details (16);
                        // donor card -> User Profile (17).
                        return BloodRequestCard(
                          request: entry,
                          onTap: () => entry.isDonor
                              ? AppNavigator.push(
                                  context,
                                  const ProfileDetailsScreen(),
                                )
                              : AppNavigator.push(
                                  context,
                                  PostDetailsScreen(request: entry),
                                ),
                        );
                      },
                    ),
                    if (i < _entries.length - 1) const SizedBox(height: 12),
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
            color: SearchResultsScreen._black,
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
          color: SearchResultsScreen._black,
        ),
        children: [
          const TextSpan(
            text: 'Search Result for ',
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
