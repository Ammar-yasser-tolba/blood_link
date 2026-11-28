import 'package:flutter/material.dart';

import '../core/utils/debouncer.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../services/blood_data_provider.dart';
import '../services/blood_data_service.dart';
import 'package:provider/provider.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/inbox_widgets.dart';
import '../widgets/search_widgets.dart';
import 'donor_search_results_screen.dart';
import 'home/home_screen.dart';
import 'more_screen.dart';
import 'post_details_screen.dart';
import 'profile_details.dart';
import 'search_results_screen.dart';
import 'tag_detail_screen.dart';
import '../l10n/app_strings.dart';

/// Search screen rebuilt from `Screen/24_Search.png`.
///
/// UI only: every tappable element has an empty callback until the navigation
/// and backend phases attach behaviour.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery});

  /// Prefills the search field — used when returning from a results screen
  /// so the query is kept.
  final String? initialQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final Debouncer _debouncer = Debouncer();

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }

  /// Live search: after a short pause with a non-empty query, open the
  /// results screen — no submit required.
  void _onQueryChanged(String value) {
    _debouncer.run(() {
      if (!mounted || value.trim().isEmpty) return;
      AppNavigator.push(
        context,
        SearchResultsScreen(query: value.trim()),
      );
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: t(context, 'Search'),
              height: AppSizes.searchTopBarHeight,
              dividerHeight: 1,
              dividerColor: AppColors.divider,
              titleStyle: AppTextStyles.notificationTopBarTitle,
              showBackButton: false,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(
                  bottom: AppSizes.searchBottomPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSizes.searchFieldTopGap),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.pagePadding,
                      ),
                      child: InboxSearchField(
                        hintText: t(context, 'Search Blood'),
                        height: AppSizes.searchFieldHeight,
                        radius: AppSizes.searchFieldRadius,
                        iconColor: AppColors.searchNavInactive,
                        hintStyle: AppTextStyles.searchFieldHint,
                        borderColor: AppColors.searchFieldBorder,
                        autofillHints: <String>[AutofillHints.name],
                        // Live search: typing opens results after a debounce;
                        // submitting still works for the keyboard action.
                        onChanged: _onQueryChanged,
                        onSubmitted: (String query) => AppNavigator.push(
                          context,
                          SearchResultsScreen(query: query),
                        ),
                        initialQuery: widget.initialQuery,
                      ),
                    ),
                    const SizedBox(height: AppSizes.searchSectionGap),
                    _SectionTitle(t(context, 'Blood Group')),
                    const SizedBox(height: AppSizes.searchSectionContentGap),
                    const _BloodGroupGrid(),
                    const SizedBox(height: AppSizes.searchSectionGap),
                    _SectionTitle(t(context, 'Best Tags')),
                    const SizedBox(height: AppSizes.searchTagsTopGap),
                    const _TagRow(),
                    const SizedBox(height: AppSizes.searchRequestTopGap),
                    _SectionTitle(t(context, 'Recent Blood Request')),
                    const SizedBox(height: AppSizes.searchSectionContentGap),
                    const _RequestList(),
                    const SizedBox(height: AppSizes.searchDonorTopGap),
                    _SectionTitle(t(context, 'Recent Blood Donor')),
                    const SizedBox(height: AppSizes.searchSectionContentGap),
                    const _DonorRow(),
                  ],
                ),
              ),
            ),
            SearchBottomNav(
              // Bottom navigation (24/27/28) -> Home (14.2) / Search / More
              // (29). pushReplacement keeps tabs from stacking duplicates.
              onHomeTap: () => AppNavigator.pushReplacement(
                context,
                const HomeScreen(),
              ),
              onSearchTap: () => AppNavigator.pushReplacement(
                context,
                const SearchScreen(),
              ),
              onMoreTap: () => AppNavigator.pushReplacement(
                context,
                const MoreScreen(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
      child: Text(text, style: AppTextStyles.searchSectionTitle),
    );
  }
}

class _BloodGroupGrid extends StatelessWidget {
  const _BloodGroupGrid();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The first warm-up frame can report width 0; do not build negative
          // chip constraints until a real width arrives.
          if (constraints.maxWidth <= 0) {
            return const SizedBox.shrink();
          }
          final gap = AppSizes.searchChipGap;
          final width = ((constraints.maxWidth - gap * 3) / 4)
              .clamp(
                AppSizes.bloodDonorPlaceMinHeight,
                AppSizes.searchChipWidth,
              )
              .toDouble();
          return Column(
            children: [
              for (var start = 0; start < BloodDataProvider.bloodGroups.length; start += 4)
                Padding(
                  padding: EdgeInsets.only(
                    top: start == 0 ? 0 : AppSizes.searchChipGap + 1,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final label in BloodDataProvider.bloodGroups.sublist(start, start + 4))
                        SearchBloodGroupChip(
                          label: label,
                          width: width,
                          // Flow: a blood-group chip opens the donor results
                          // list for that group (25).
                          onTap: () => AppNavigator.push(
                            context,
                            DonorSearchResultsScreen(bloodGroup: label),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _TagRow extends StatelessWidget {
  const _TagRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
      child: Wrap(
        spacing: AppSizes.searchTagGap,
        runSpacing: 4,
        children: [
          for (final tag in context.watch<BloodDataProvider>().bestTags)
            SearchTagChip(
              label: tag,
              // Flow: tag chip -> Tag results (39).
              onTap: () => AppNavigator.push(
                context,
                TagDetailScreen(tag: tag),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
      child: Column(
        children: [
          for (final request in context
              .watch<BloodDataProvider>()
              .visibleRequests
              .take(3))
            Padding(
              padding: EdgeInsets.only(
                top: identical(request, context
                    .read<BloodDataProvider>()
                    .visibleRequests
                    .first)
                    ? 0
                    : AppSizes.searchCardGap,
              ),
              child: SearchRequestCard(
                title: request.title,
                hospital: request.hospitalName ?? '',
                date: request.dateLabel(
                      Localizations.localeOf(context).languageCode,
                    ) ??
                    '',
                // Flow: request card -> Post Details (16).
                onTap: () => AppNavigator.push(
                  context,
                  PostDetailsScreen(request: request),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DonorRow extends StatelessWidget {
  const _DonorRow();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
      child: Builder(
        builder: (context) {
          final donors = context.watch<BloodDataProvider>().donors;
          if (donors.isEmpty) return const SizedBox.shrink();
          return SearchDonorCard(
            donor: donors.first,
            // Flow: donor card -> User Profile (17) of THAT donor.
            onTap: () => AppNavigator.push(
              context,
              ProfileDetailsScreen(subject: BloodDataService.donorSubject(donors.first)),
            ),
          );
        },
      ),
    );
  }
}

