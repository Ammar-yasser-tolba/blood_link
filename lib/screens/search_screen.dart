import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_routes.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/donor_model.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/inbox_widgets.dart';
import '../widgets/search_widgets.dart';

/// Search screen rebuilt from `Screen/24_Search.png`.
///
/// UI only: every tappable element has an empty callback until the navigation
/// and backend phases attach behaviour.
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  static const List<String> _bloodGroups = [
    'A+',
    'B+',
    'AB+',
    'O+',
    'A-',
    'B-',
    'AB-',
    'O-',
  ];

  static const List<String> _tags = ['#Baby', '#01dman', '#Urgents'];

  static const List<_RequestData> _requests = [
    _RequestData('Emergency B+ Blood Need for oldman', 'Hospital Name',
        '12 Feb 2022'),
    _RequestData('Blood Needed for oldman (B+)', 'Hospital Name',
        '12 Feb 2022'),
  ];

  static const DonorModel _donor = DonorModel(
    name: 'Cameron Williamson',
    phoneNumber: '+8801818121212',
    bloodGroup: 'B+',
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(
              title: 'Search',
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
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSizes.pagePadding,
                      ),
                      child: InboxSearchField(
                        hintText: 'Search Blood',
                        height: AppSizes.searchFieldHeight,
                        radius: AppSizes.searchFieldRadius,
                        iconColor: AppColors.searchNavInactive,
                        hintStyle: AppTextStyles.searchFieldHint,
                        borderColor: AppColors.searchFieldBorder,
                        autofillHints: <String>[AutofillHints.name],
                      ),
                    ),
                    const SizedBox(height: AppSizes.searchSectionGap),
                    const _SectionTitle('Blood Group'),
                    const SizedBox(height: AppSizes.searchSectionContentGap),
                    const _BloodGroupGrid(),
                    const SizedBox(height: AppSizes.searchSectionGap),
                    const _SectionTitle('Best Tags'),
                    const SizedBox(height: AppSizes.searchTagsTopGap),
                    const _TagRow(),
                    const SizedBox(height: AppSizes.searchRequestTopGap),
                    const _SectionTitle('Recent Blood Request'),
                    const SizedBox(height: AppSizes.searchSectionContentGap),
                    const _RequestList(),
                    const SizedBox(height: AppSizes.searchDonorTopGap),
                    const _SectionTitle('Recent Blood Donor'),
                    const SizedBox(height: AppSizes.searchSectionContentGap),
                    const _DonorRow(),
                  ],
                ),
              ),
            ),
            SearchBottomNav(
              onHomeTap: () {},
              onSearchTap: () {},
              onMoreTap: () {},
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
                          onTap: () {},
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
            SearchTagChip(label: tag, onTap: () {}),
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
                top: request == SearchScreen._requests.first
                    ? 0
                    : AppSizes.searchCardGap,
              ),
              child: SearchRequestCard(
                title: request.title,
                hospital: request.hospital,
                date: request.date,
                onTap: () {},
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
        onTap: () =>
            Navigator.of(context).pushNamed(AppRoutes.profileDetails),
      ),
    );
  }
}

class _RequestData {
  const _RequestData(this.title, this.hospital, this.date);

  final String title;
  final String hospital;
  final String date;
}
