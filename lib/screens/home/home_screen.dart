import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/constants/blood_groups.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/user_provider.dart';
import '../../routes/app_routes.dart';
import 'home_content.dart';
import 'widgets/activity_card.dart';
import 'widgets/blood_group_chip.dart';
import 'widgets/contribution_tile.dart';
import 'widgets/home_bottom_nav.dart';
import 'widgets/home_header.dart';
import 'widgets/home_promo_banner.dart';
import 'widgets/home_section_header.dart';
import 'widgets/recent_post_card.dart';
import 'widgets/recently_viewed_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Watches the single app-wide user state. Any update made anywhere in the
    // app rebuilds this screen automatically.
    final UserModel user = context.watch<UserProvider>().user;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              HomeHeader(
                user: user,
                onSearchChanged: (_) {},
                onSearchSubmitted: (_) {},
                onMessagesPressed: () {},
                onNotificationsPressed: () {},
                onProfilePressed: () {
                  Navigator.of(context).pushNamed(AppRoutes.profileSetupStep1);
                },
              ),
              const SizedBox(height: AppSpacing.contentTopGap),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: HomePromoBanner(),
              ),
              const SizedBox(height: AppSpacing.sectionTopGap),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: HomeSectionHeader(title: 'Activity As'),
              ),
              const SizedBox(height: AppSpacing.sectionHeaderGap),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: _buildActivityGrid(),
              ),
              const SizedBox(height: AppSpacing.sectionTopGap),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: HomeSectionHeader(title: 'Blood Group'),
              ),
              const SizedBox(height: AppSpacing.sectionHeaderGap),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: _buildBloodGroupGrid(),
              ),
              const SizedBox(height: AppSpacing.sectionTopGap),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: HomeSectionHeader(title: 'Recently Viewed'),
              ),
              const SizedBox(height: AppSpacing.sectionHeaderGap),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: _buildRecentlyViewedList(),
              ),
              const SizedBox(height: AppSpacing.sectionTopGap),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: HomeSectionHeader(title: 'Our Contribution'),
              ),
              const SizedBox(height: AppSpacing.sectionHeaderGap),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: _buildContributionGrid(),
              ),
              const SizedBox(height: 32),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: HomeSectionHeader(title: 'Recent Post'),
              ),
              const SizedBox(height: AppSpacing.sectionHeaderGap),
              _buildRecentPosts(),
              const SizedBox(height: AppSpacing.contentTopGap),
            ],
          ),
        ),
        bottomNavigationBar: HomeBottomNav(onItemSelected: (int index) {
          if (index == 2) {
            Navigator.of(context).pushNamed(AppRoutes.donateUs);
          }
        }),
      ),
    );
  }

  Widget _buildActivityGrid() {
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: ActivityCard(item: activityItems[0], onTap: () {}),
            ),
            const SizedBox(width: AppSpacing.activityGridGap),
            Expanded(
              child: ActivityCard(item: activityItems[1], onTap: () {}),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.activityRowGap),
        Row(
          children: <Widget>[
            Expanded(
              child: ActivityCard(item: activityItems[2], onTap: () {}),
            ),
            const SizedBox(width: AppSpacing.activityGridGap),
            Expanded(
              child: ActivityCard(item: activityItems[3], onTap: () {}),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBloodGroupGrid() {
    return Column(
      children: <Widget>[
        _buildBloodGroupRow(bloodGroups.sublist(0, 4)),
        const SizedBox(height: AppSpacing.bloodChipGap),
        _buildBloodGroupRow(bloodGroups.sublist(4, 8)),
      ],
    );
  }

  Widget _buildBloodGroupRow(List<String> groups) {
    return Row(
      children: <Widget>[
        for (int index = 0; index < groups.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(width: AppSpacing.bloodChipGap),
          Expanded(
            child: BloodGroupChip(label: groups[index], onTap: () {}),
          ),
        ],
      ],
    );
  }

  Widget _buildRecentlyViewedList() {
    return Column(
      children: <Widget>[
        for (
          int index = 0;
          index < recentlyViewedItems.length;
          index++
        ) ...<Widget>[
          if (index > 0) const SizedBox(height: AppSpacing.recentCardGap),
          RecentlyViewedCard(item: recentlyViewedItems[index], onTap: () {}),
        ],
      ],
    );
  }

  Widget _buildContributionGrid() {
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int index = 0; index < 3; index++) ...<Widget>[
              if (index > 0) const SizedBox(width: AppSpacing.contributionGap),
              Expanded(child: ContributionTile(item: contributionItems[index])),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.contributionGap),
        Row(
          children: <Widget>[
            for (int index = 3; index < 6; index++) ...<Widget>[
              if (index > 3) const SizedBox(width: AppSpacing.contributionGap),
              Expanded(child: ContributionTile(item: contributionItems[index])),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildRecentPosts() {
    return SizedBox(
      height: AppSpacing.postCardHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(
          left: AppSpacing.screenPadding,
          right: AppSpacing.screenPadding,
        ),
        itemCount: recentPostItems.length,
        separatorBuilder: (BuildContext context, int index) {
          return const SizedBox(width: AppSpacing.postCardGap);
        },
        itemBuilder: (BuildContext context, int index) {
          return RecentPostCard(item: recentPostItems[index], onTap: () {});
        },
      ),
    );
  }
}
