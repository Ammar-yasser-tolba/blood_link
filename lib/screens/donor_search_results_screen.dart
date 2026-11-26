import 'package:flutter/material.dart';

import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../services/blood_data_provider.dart';
import 'package:provider/provider.dart';
import '../widgets/blood_request_card.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/list_status_view.dart';
import '../widgets/custom_search_bar.dart';
import 'profile_details.dart';
import 'search_screen.dart';
import '../l10n/app_strings.dart';

/// Blood Search donor results — flow screen 25 ("B+" donor results).
///
/// Same layout family as [SearchResultsScreen] (flow 27) but lists donors
/// only: each card shows the donor name and phone number and opens the
/// User Profile screen.
class DonorSearchResultsScreen extends StatelessWidget {
  const DonorSearchResultsScreen({super.key, this.bloodGroup});

  /// The blood group being searched (e.g. 'B+'). Null shows all donors.
  final String? bloodGroup;

  static const Color _black = Color(0xFF111111);
  static const Color _dividerColor = Color(0xFFF4F4F7);

  String get _query => bloodGroup ?? 'B+';

  List<BloodRequestModel> _donors(BuildContext context) => context
      .watch<BloodDataProvider>()
      .donorResults(bloodGroup: bloodGroup);

  @override
  Widget build(BuildContext context) {
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final donors = _donors(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(),
            const Divider(height: 1, thickness: 1, color: _dividerColor),
            Expanded(
              child: ListStatusView(
                loading: data.isLoading,
                error: data.hasError,
                onRetry: data.retry,
                child: RefreshIndicator(
                  onRefresh: () async => data.retry(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
                children: [
                  CustomSearchBar(
                    query: '$_query Blood',
                    onTap: () => AppNavigator.pushReplacement(
                      context,
                      SearchScreen(initialQuery: _query),
                    ),
                  ),
                  const SizedBox(height: 28),
                  _ResultHeading(query: '$_query Blood'),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${donors.length} ${t(context, donors.length == 1 ? 'result' : 'results')}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF6E6B6B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  for (int i = 0; i < donors.length; i++) ...[
                    BloodRequestCard(
                      request: donors[i],
                      // Flow: donor card -> that donor's User Profile.
                      onTap: () => AppNavigator.push(
                        context,
                        ProfileDetailsScreen(subject: donors[i]),
                      ),
                    ),
                    if (i < donors.length - 1) const SizedBox(height: 12),
                  ],
                  if (donors.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Center(child: Text(t(context, 'Sorry nothing found'))),
                    ),
                ],
                  ),
                ),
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
    return SizedBox(
      height: 56,
      child: Center(
        child: Text(
          t(context, 'Search'),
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
          TextSpan(
            text: '${t(context, 'Search Result for')} ',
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
