import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/utils/debouncer.dart';
import '../../core/constants/blood_groups.dart';
import '../../core/theme/app_colors.dart';
import '../../models/blood_request_model.dart';
import '../../models/user_model.dart';
import '../../navigation/app_navigator.dart';
import '../../providers/user_provider.dart';
import '../../services/app_prefs.dart';
import '../../services/blood_data_provider.dart';
import '../../services/notification_service.dart';
import '../../l10n/app_strings.dart';
import '../../services/user_service.dart';
import '../blood_donor.dart';
import '../blood_request_screen.dart';
import '../blog_screen.dart';
import '../create_donor_blood_screen.dart';
import '../create_request.dart';
import '../donor_search_results_screen.dart';
import '../inbox_screen.dart';
import '../more_screen.dart';
import '../notification_screen.dart';
import '../post_details_screen.dart';
import '../../widgets/donation_age_notice.dart';
import '../search_results_screen.dart';
import '../search_screen.dart';
import '../../widgets/avatar_photo_dialog.dart';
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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _postsController = PageController();
  int _currentPostPage = 0;

  StreamSubscription<List<AppNotification>>? _notifSub;
  final Set<String> _seenNotificationIds = <String>{};
  bool _notifPrimed = false;
  final Debouncer _searchDebouncer = Debouncer();

  /// Live search: typing in the header field opens/updates the results
  /// screen after a short debounce — no submit needed.
  void _onSearchChanged(String value) {
    _searchDebouncer.run(() {
      if (!mounted || value.trim().isEmpty) return;
      AppNavigator.pushThemed(
        context,
        SearchResultsScreen(query: value.trim()),
      );
    });
  }

  @override
  void initState() {
    super.initState();
    // In-app banner: while Home is open, a newly arrived unread notification
    // shows a SnackBar (real push while closed needs FCM/Blaze — out of scope).
    _notifSub = NotificationService.notificationsStream().listen(
      _onNotifications,
      onError: (Object e) => debugPrint('notifications listener: $e'),
    );
  }

  void _onNotifications(List<AppNotification> items) {
    final List<AppNotification> fresh = items
        .where((AppNotification n) =>
            !n.read && !_seenNotificationIds.contains(n.id))
        .toList();
    for (final AppNotification n in items) {
      _seenNotificationIds.add(n.id);
    }
    if (!_notifPrimed) {
      _notifPrimed = true;
      return; // don't banner notifications that already existed
    }
    if (fresh.isEmpty || !mounted) return;
    // Notifications switch OFF: documents are still written and the screen
    // stays live — only the banner is gated.
    if (!AppPrefs.notificationsEnabled) return;
    final AppNotification n = fresh.first;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${n.title} — ${n.subtitle}'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: t(context, 'View'),
          onPressed: () => openNotificationTarget(context, n),
        ),
      ),
    );
  }

  /// Donate Blood switch: the ONE write pattern — UserProvider + users doc +
  /// AppPrefs via UserService, then the donors doc via BloodDataProvider.
  Future<void> _setDonateAvailability(bool value) async {
    final UserProvider users = context.read<UserProvider>();
    final BloodDataProvider data = context.read<BloodDataProvider>();
    await UserService.updateField(
      users,
      field: 'donateBloodEnabled',
      value: value,
    );
    final UserModel u = users.user;
    await data.setDonorAvailability(
          available: value,
          name: u.name,
          bloodGroup: u.bloodGroup,
          city: u.city,
          phone: u.mobile,
        );
    // Soft notice only — the toggle is never blocked.
    final int? age = u.age;
    if (value && age != null && age < 18 && mounted) {
      await showDonationAgeNotice(context);
    }
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    _searchDebouncer.dispose();
    _postsController.dispose();
    super.dispose();
  }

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
              ValueListenableBuilder<bool>(
                valueListenable: AppPrefs.notificationsEnabledListenable,
                builder: (BuildContext context, bool notifyOn, Widget? _) {
                  return StreamBuilder<int>(
                stream: NotificationService.unreadCountStream(),
                initialData: 0,
                builder: (BuildContext context, AsyncSnapshot<int> snap) {
                  return HomeHeader(
                user: user,
                // Flow: "Search Blood" bar -> Search (24); a submitted query
                // opens the results list (27) filtered by that query.
                onSearchChanged: _onSearchChanged,
                onSearchSubmitted: (String query) =>
                    AppNavigator.pushThemed(
                  context,
                  SearchResultsScreen(query: query),
                ),
                // Flow: mail icon -> Inbox (22), bell icon -> Notification (21).
                onMessagesPressed: () => AppNavigator.push(
                  context,
                  const InboxScreen(),
                ),
                onNotificationsPressed: () => AppNavigator.push(
                  context,
                  const NotificationScreen(),
                ),
                // Flow: own avatar -> Change photo dialog (gallery upload).
                onProfilePressed: () => showChangePhotoDialog(context),
                notificationBadgeCount: notifyOn ? (snap.data ?? 0) : 0,
                onDonateChanged: _setDonateAvailability,
                  );
                },
                  );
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
                child: _buildActivityGrid(context),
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
                child: _buildBloodGroupGrid(context),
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
                child: _buildRecentlyViewedList(context),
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
                child: _buildContributionGrid(context),
              ),
              const SizedBox(height: 32),
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: HomeSectionHeader(title: 'Recent Post'),
              ),
              const SizedBox(height: AppSpacing.sectionHeaderGap),
              _buildRecentPosts(context),
              const SizedBox(height: AppSpacing.contentTopGap),
            ],
          ),
        ),
        bottomNavigationBar: HomeBottomNav(
          onItemSelected: (int index) {
            // Bottom navigation goes to 14.2 Home, 24 Search, 29 More.
            // pushReplacementThemed swaps the tab without stacking dupes.
            if (index == 1) {
              AppNavigator.pushReplacementThemed(
                context,
                const SearchScreen(),
              );
            } else if (index == 2) {
              AppNavigator.pushReplacementThemed(
                context,
                const MoreScreen(),
              );
            }
          },
        ),
      ),
    );
  }

  /// "Activity As" cards in design order:
  /// Blood Donor -> 19, Blood Recepent -> 15, Create Post -> 23, Blood Given -> 31.
  Widget _buildActivityGrid(BuildContext context) {
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final bool ready = data.statsReady;
    final List<ActivityItem> items = activityItemsFor(<String>[
      ready ? '${data.availableDonorsCount}' : '—',
      ready ? '${data.openRequestsCount}' : '—',
      t(context, "It's Easy! 3 Step"),
      t(context, "It's Easy! 1 Step"),
    ]);
    final List<VoidCallback> destinations = <VoidCallback>[
      () => AppNavigator.pushThemed(context, const BloodDonorScreen()),
      () => AppNavigator.pushThemed(context, const BloodRequestScreen()),
      () => AppNavigator.pushThemed(context, const CreateRequestScreen()),
      () =>
          AppNavigator.pushThemed(context, const CreateDonorBloodScreen()),
    ];
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: ActivityCard(
                item: items[0],
                onTap: destinations[0],
              ),
            ),
            const SizedBox(width: AppSpacing.activityGridGap),
            Expanded(
              child: ActivityCard(
                item: items[1],
                onTap: destinations[1],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.activityRowGap),
        Row(
          children: <Widget>[
            Expanded(
              child: ActivityCard(
                item: items[2],
                onTap: destinations[2],
              ),
            ),
            const SizedBox(width: AppSpacing.activityGridGap),
            Expanded(
              child: ActivityCard(
                item: items[3],
                onTap: destinations[3],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBloodGroupGrid(BuildContext context) {
    return Column(
      children: <Widget>[
        _buildBloodGroupRow(context, bloodGroups.sublist(0, 4)),
        const SizedBox(height: AppSpacing.bloodChipGap),
        _buildBloodGroupRow(context, bloodGroups.sublist(4, 8)),
      ],
    );
  }

  Widget _buildBloodGroupRow(BuildContext context, List<String> groups) {
    return Row(
      children: <Widget>[
        for (int index = 0; index < groups.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(width: AppSpacing.bloodChipGap),
          Expanded(
            // Flow: a blood-group chip opens the donor results for that
            // group (25 Blood Search).
            child: BloodGroupChip(
              label: groups[index],
              // Each chip opens donor results for ITS OWN group.
              onTap: () => AppNavigator.pushThemed(
                context,
                DonorSearchResultsScreen(bloodGroup: groups[index]),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRecentlyViewedList(BuildContext context) {
    final items = recentlyViewedItems(
      context.watch<BloodDataProvider>().visibleRequests,
      languageCode: Localizations.localeOf(context).languageCode,
    );
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: <Widget>[
        for (int index = 0; index < items.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: AppSpacing.recentCardGap),
          // Flow: Recently Viewed card -> Post Details (16).
          RecentlyViewedCard(
            item: items[index],
            onTap: () => AppNavigator.push(
              context,
              PostDetailsScreen(request: items[index].request),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildContributionGrid(BuildContext context) {
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final bool ready = data.statsReady;
    final List<ContributionItem> items = contributionItemsFor(
      <String>[
        t(context, 'Available Donors'),
        t(context, 'Blood Requests'),
        t(context, 'Registered Users'),
        t(context, 'Open Requests'),
        t(context, 'Urgent Requests'),
        t(context, 'Tags'),
      ],
      ready
          ? <int>[
              data.availableDonorsCount,
              data.requests.length,
              data.usersCount,
              data.openRequestsCount,
              data.urgentRequestsCount,
              data.allTags.length,
            ]
          : const <int>[],
      '—',
    );
    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int index = 0; index < 3; index++) ...<Widget>[
              if (index > 0) const SizedBox(width: AppSpacing.contributionGap),
              Expanded(child: ContributionTile(item: items[index])),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.contributionGap),
        Row(
          children: <Widget>[
            for (int index = 3; index < 6; index++) ...<Widget>[
              if (index > 3) const SizedBox(width: AppSpacing.contributionGap),
              Expanded(child: ContributionTile(item: items[index])),
            ],
          ],
        ),
      ],
    );
  }

  /// Neutral image for request cards — requests have no photo, so the
  /// blood-drop asset stands in (spec: posts need no image).
  static const String _postFallbackImage =
      'assets/images/Icons/blood_drop_avatar.png';

  Widget _buildRecentPosts(BuildContext context) {
    // "Recent Post" shows the newest REAL requests from Firestore (visible
    // to every user). When there are none yet, the promo cards remain.
    final List<BloodRequestModel> posts = context
        .watch<BloodDataProvider>()
        .visibleRequests
        .take(5)
        .toList(growable: false);
    final bool usePosts = posts.isNotEmpty;
    final int count = usePosts ? posts.length : recentPostItems.length;
    return Column(
      children: <Widget>[
        SizedBox(
          height: AppSpacing.postCardHeight,
          child: PageView.builder(
            controller: _postsController,
            itemCount: count,
            onPageChanged: (int index) {
              setState(() => _currentPostPage = index);
            },
            itemBuilder: (BuildContext context, int index) {
              if (usePosts) {
                final BloodRequestModel post = posts[index];
                // Flow: a request card -> Post Details (16).
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: RecentPostCard(
                      item: RecentPostItem(
                        title: post.title,
                        imageAsset: _postFallbackImage,
                      ),
                      onTap: () => AppNavigator.push(
                        context,
                        PostDetailsScreen(request: post),
                      ),
                    ),
                  ),
                );
              }
              // Flow: Recent Post card -> Blog (41).
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: RecentPostCard(
                    item: recentPostItems[index],
                    onTap: () =>
                        AppNavigator.pushThemed(context, const BlogScreen()),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Page indicator: updates while scrolling and jumps on tap.
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (int i = 0; i < count; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 6),
              GestureDetector(
                onTap: () => _postsController.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _currentPostPage
                        ? AppColors.primary
                        : AppColors.bannerDotInactive,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
