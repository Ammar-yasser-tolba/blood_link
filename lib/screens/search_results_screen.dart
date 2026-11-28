import 'package:flutter/material.dart';

import '../core/utils/debouncer.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../services/blood_data_provider.dart';
import 'package:provider/provider.dart';
import '../widgets/blood_request_card.dart';
import '../widgets/custom_bottom_nav_bar.dart';
import '../widgets/custom_search_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import 'post_details_screen.dart';
import 'profile_details.dart';
import '../l10n/app_strings.dart';

/// General search results — flow screen 27.
///
/// [query] is the text the user submitted; results come from
/// [BloodDataService.searchAll] (requests + donors). The search bar is a
/// live field — results update on every keystroke after a short debounce.
/// An empty result set shows the empty state (28).
class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({super.key, this.query = ''});

  final String query;

  static const Color _black = Color(0xFF111111);
  static const Color _dividerColor = Color(0xFFF4F4F7);

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late final TextEditingController _controller;
  final Debouncer _debouncer = Debouncer();
  late String _query;

  @override
  void initState() {
    super.initState();
    _query = widget.query;
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debouncer.run(() {
      if (mounted) setState(() => _query = value);
    });
  }

  Widget _searchBar(BuildContext context, String displayQuery) {
    return CustomSearchBar(
      query: displayQuery,
      controller: _controller,
      onChanged: _onQueryChanged,
      onSubmitted: (String value) {
        _debouncer.cancel();
        setState(() => _query = value);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final List<BloodRequestModel> entries = data.searchAll(_query);
    final String displayQuery =
        _query.isEmpty ? t(context, 'B+ Blood') : _query;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(),
            const Divider(
              height: 1,
              thickness: 1,
              color: SearchResultsScreen._dividerColor,
            ),
            Expanded(
              child: ListStatusView(
                loading: data.isLoading,
                error: data.hasError,
                onRetry: data.retry,
                child: RefreshIndicator(
                  onRefresh: () async => data.retry(),
                  child: entries.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
                          children: [
                            _searchBar(context, displayQuery),
                            const SizedBox(height: 28),
                            _ResultHeading(query: displayQuery),
                            _ResultCount(count: entries.length),
                            const SizedBox(height: 24),
                            const EmptyStateView(),
                          ],
                        )
                      : ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
                          children: [
                            _searchBar(context, displayQuery),
                            const SizedBox(height: 28),
                            _ResultHeading(query: displayQuery),
                            _ResultCount(count: entries.length),
                            const SizedBox(height: 24),
                            for (int i = 0; i < entries.length; i++) ...[
                              Builder(
                                builder: (context) {
                                  final BloodRequestModel entry = entries[i];
                                  // Flow: request card -> Post Details (16);
                                  // donor card -> User Profile (17).
                                  return BloodRequestCard(
                                    request: entry,
                                    onTap: () => entry.isDonor
                                        ? AppNavigator.push(
                                            context,
                                            ProfileDetailsScreen(subject: entry),
                                          )
                                        : AppNavigator.push(
                                            context,
                                            PostDetailsScreen(request: entry),
                                          ),
                                  );
                                },
                              ),
                              if (i < entries.length - 1)
                                const SizedBox(height: 12),
                            ],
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
            color: SearchResultsScreen._black,
          ),
        ),
      ),
    );
  }
}

class _ResultCount extends StatelessWidget {
  final int count;

  const _ResultCount({required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        '$count ${t(context, count == 1 ? 'result' : 'results')}',
        style: const TextStyle(fontSize: 13, color: Color(0xFF6E6B6B)),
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
