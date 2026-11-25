import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/donor_model.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../services/blood_data_service.dart';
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
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  static List<String> get _bloodGroups => BloodDataService.bloodGroups;

  static List<String> get _tags => BloodDataService.bestTags;

  static List<BloodRequestModel> get _requests =>
      BloodDataService.bloodRequests;

  static DonorModel get _donor => BloodDataService.donors.first;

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
                        // Flow: submitting a search opens the results list
                        // filtered by the typed query.
                        onSubmitted: (String query) => AppNavigator.push(
                          context,
                          SearchResultsScreen(query: query),
                        ),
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
              // Bottom navigation (24/27/28) -> Home (14.2) / Search / More (29).
              onHomeTap: () => AppNavigator.push(
                context,
                const HomeScreen(),
              ),
              onSearchTap: () {},
              onMoreTap: () => AppNavigator.push(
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
              for (var start = 0; start < SearchScreen._bloodGroups.length; start += 4)
                Padding(
                  padding: EdgeInsets.only(
                    top: start == 0 ? 0 : AppSizes.searchChipGap + 1,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final label in SearchScreen._bloodGroups.sublist(start, start + 4))
                        SearchBloodGroupChip(
                          label: label,
                          width: width,
                          // Flow: a blood-group chip opens the donor results
                          // list for that group (25).
                          onTap: () => AppNavigator.push(
                            context,
                            const DonorSearchResultsScreen(),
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
          for (final tag in SearchScreen._tags)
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
          for (final request in SearchScreen._requests)
            Padding(
              padding: EdgeInsets.only(
                top: identical(request, SearchScreen._requests.first)
                    ? 0
                    : AppSizes.searchCardGap,
              ),
              child: SearchRequestCard(
                title: request.title,
                hospital: request.hospitalName ?? '',
                date: request.date ?? '',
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
      child: SearchDonorCard(
        donor: SearchScreen._donor,
        onTap: () => AppNavigator.push(
          context,
          const ProfileDetailsScreen(),
        ),
      ),
    );
  }
}


