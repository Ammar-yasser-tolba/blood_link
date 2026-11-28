import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/blood_groups.dart';
import '../../core/theme/bl_colors.dart';
import '../../core/theme/bl_theme.dart';
import '../../core/utils/debouncer.dart';
import '../../l10n/app_strings.dart';
import '../../models/blood_request_model.dart';
import '../../models/user_model.dart';
import '../../navigation/app_navigator.dart';
import '../../providers/user_provider.dart';
import '../../services/app_prefs.dart';
import '../../services/blood_data_provider.dart';
import '../../services/notification_service.dart';
import '../../services/user_service.dart';
import '../../widgets/bl/bl_card.dart';
import '../../widgets/donation_age_notice.dart';
import '../../widgets/empty_state_view.dart';
import '../blood_donor.dart';
import '../blood_request_screen.dart';
import '../create_donor_blood_screen.dart';
import '../create_request.dart';
import '../donor_search_results_screen.dart';
import '../inbox_screen.dart';
import '../more_screen.dart';
import '../notification_screen.dart';
import '../post_details_screen.dart';
import '../recent_posts_screen.dart';
import '../registered_users_screen.dart';
import '../search_results_screen.dart';
import '../search_screen.dart';
import '../profile_setup/profile_setup_step1_screen.dart';
import 'home_content.dart';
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
  StreamSubscription<List<AppNotification>>? _notifSub;
  final Set<String> _seenNotificationIds = <String>{};
  bool _notifPrimed = false;
  final Debouncer _searchDebouncer = Debouncer();

  /// Live search: typing in the header field opens/updates the results
  /// screen after a short debounce — no submit needed.
  void _onSearchChanged(String value) {
    _searchDebouncer.run(() {
      if (!mounted || value.trim().isEmpty) return;
      AppNavigator.push(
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
        content: Text('${t(context, n.title)} — ${n.subtitle}'),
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watches the single app-wide user state. Any update made anywhere in the
    // app rebuilds this screen automatically.
    final BlColors c = context.bl;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final UserModel user = context.watch<UserProvider>().user;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: c.background,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.background,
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
                    AppNavigator.push(
                  context,
                  SearchResultsScreen(query: query),
                ),
                onFilterPressed: () =>
                    AppNavigator.push(context, const SearchScreen()),
                // Flow: mail icon -> Inbox (22), bell icon -> Notification (21).
                onMessagesPressed: () => AppNavigator.push(
                  context,
                  const InboxScreen(),
                ),
                onNotificationsPressed: () => AppNavigator.push(
                  context,
                  const NotificationScreen(),
                ),
                // Flow: own avatar -> Profile Setup (edit mode, prefilled).
                onProfilePressed: () => AppNavigator.push(
                  context,
                  const ProfileSetupStep1Screen(isEdit: true),
                ),
                notificationBadgeCount: notifyOn ? (snap.data ?? 0) : 0,
                onDonateChanged: _setDonateAvailability,
                  );
                },
                  );
                },
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: HomePromoBanner(
                  onDonateNow: () => AppNavigator.push(
                    context,
                    const CreateDonorBloodScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildStatsRow(context),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: HomeSectionHeader(
                  title: 'Blood group',
                  onSeeAll: () =>
                      AppNavigator.push(context, const BloodDonorScreen()),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildBloodSupply(context, user),
              ),
              const SizedBox(height: 16),
              _buildBloodGroupGrid(context),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: HomeSectionHeader(
                  title: 'Recently viewed',
                  onSeeAll: () => AppNavigator.push(
                    context,
                    const BloodRequestScreen(allGroups: true),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildRecentlyViewedList(context),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: HomeSectionHeader(title: 'Our contribution'),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildContributionGrid(context),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: HomeSectionHeader(
                  title: 'Recent posts',
                  seeAllLabel: 'View more',
                  onSeeAll: () => AppNavigator.push(
                    context,
                    const RecentPostsScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildRecentPosts(context),
              const SizedBox(height: 16),
              if (context
                  .watch<BloodDataProvider>()
                  .visibleRequests
                  .isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Center(
                    child: Text(
                      t(context, "You're all caught up"),
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(color: c.hint),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
        bottomNavigationBar: HomeBottomNav(
          onItemSelected: (int index) {
            // Bottom navigation goes to 14.2 Home, 24 Search, 29 More.
            // pushReplacement swaps the tab without stacking dupes.
            if (index == 1) {
              AppNavigator.pushReplacement(
                context,
                const SearchScreen(),
              );
            } else if (index == 2) {
              AppNavigator.pushReplacement(
                context,
                const MoreScreen(),
              );
            }
          },
        ),
      ),
    );
  }

  /// Stats row (design 14.2): Donors / Requests live counts, "Create post"
  /// shortcut and the user's own registered-donor count ("Blood given").
  Widget _buildStatsRow(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final bool ready = data.statsReady;
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    final int myDonors = uid == null
        ? 0
        : data.donors.where((d) => d.ownerId == uid).length;

    Widget stat(String value, String label, {VoidCallback? onTap}) {
      final Widget content = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            value,
            style: tt.headlineSmall?.copyWith(
              color: c.ink,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            t(context, label),
            style: tt.labelSmall?.copyWith(color: c.hint),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
      if (onTap == null) return Expanded(child: content);
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: content,
          ),
        ),
      );
    }

    return Row(
      children: <Widget>[
        stat(ready ? '${data.availableDonorsCount}' : '—', 'Donors'),
        stat(ready ? '${data.openRequestsCount}' : '—', 'Requests'),
        stat(
          '',
          'Create post',
          onTap: () =>
              AppNavigator.push(context, const CreateRequestScreen()),
        ),
        stat('$myDonors', 'Blood given'),
      ],
    );
  }

  /// "BLOODSUPPLY.{CITY}" card: real per-group counts of available donors in
  /// the user's city (all donors when the city is unknown) plus a supply
  /// level computed from the total.
  Widget _buildBloodSupply(BuildContext context, UserModel user) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final BloodDataProvider data = context.watch<BloodDataProvider>();

    final String city = (user.city ?? '').trim();
    final String cityKey = city.toLowerCase();
    final Map<String, int> counts = <String, int>{
      for (final String g in bloodGroups) g: 0,
    };
    int total = 0;
    for (final d in data.donors) {
      if (!d.available) continue;
      if (cityKey.isNotEmpty &&
          (d.city ?? '').trim().toLowerCase() != cityKey) {
        continue;
      }
      if (counts.containsKey(d.bloodGroup)) {
        counts[d.bloodGroup] = counts[d.bloodGroup]! + 1;
        total++;
      }
    }

    final String level = total < 15
        ? 'LOW'
        : total < 40
            ? 'MEDIUM'
            : 'HIGH';
    final Color levelColor = level == 'LOW'
        ? c.badgeUrgentFg
        : level == 'MEDIUM'
            ? c.badgeVerifiedFg
            : c.badgeOpenFg;
    final Color levelBg = level == 'LOW'
        ? c.badgeUrgentBg
        : level == 'MEDIUM'
            ? c.badgeVerifiedBg
            : c.badgeOpenBg;

    return BlCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'BLOODSUPPLY.${city.isEmpty ? 'EGYPT' : city.toUpperCase()}',
                  style: tt.labelMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: levelBg,
                  borderRadius: BorderRadius.circular(BlTheme.radiusBadge),
                ),
                child: Text(
                  t(context, level),
                  style: tt.labelSmall?.copyWith(
                    color: levelColor,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Counts stay LTR so A+..O- never mirror in Arabic.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < bloodGroups.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        Text(
                          '${counts[bloodGroups[i]]}',
                          style: tt.titleMedium?.copyWith(
                            color: c.ink,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          bloodGroups[i],
                          style: tt.labelSmall?.copyWith(color: c.hint),
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBloodGroupGrid(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: <Widget>[
          for (final String group in bloodGroups)
            // Each chip opens donor results for ITS OWN group (25).
            SizedBox(
              width: (MediaQuery.sizeOf(context).width - 48 - 30) / 4,
              child: BloodGroupChip(
                label: group,
                onTap: () => AppNavigator.push(
                  context,
                  DonorSearchResultsScreen(bloodGroup: group),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentlyViewedList(BuildContext context) {
    final items = recentlyViewedItems(
      context.watch<BloodDataProvider>().visibleRequests,
      unitsSuffix: t(context, 'units'),
      unitSuffix: t(context, 'unit'),
      languageCode: Localizations.localeOf(context).languageCode,
    );
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: <Widget>[
        for (int index = 0; index < items.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: 12),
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

  /// "Our Contribution": 4 live tiles — Donors / Requests / Urgent / Users.
  Widget _buildContributionGrid(BuildContext context) {
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final bool ready = data.statsReady;
    final List<ContributionItem> items = contributionItemsFor(
      <String>[
        'Donors',
        'Requests',
        'Urgent',
        'Users',
      ],
      ready
          ? <int>[
              data.donors.length,
              data.requests.length,
              data.urgentRequestsCount,
              data.usersCount,
            ]
          : const <int>[],
      '—',
    );
    // Each tile opens its own live list (see _openContribution).
    Widget tile(int index) => Expanded(
          child: ContributionTile(
            item: items[index],
            onTap: () => _openContribution(context, index),
          ),
        );
    return Row(
      children: <Widget>[
        for (int index = 0; index < items.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(width: 10),
          tile(index),
        ],
      ],
    );
  }

  /// Routes each "Our Contribution" tile to its live list:
  /// donors / requests / urgent / users.
  void _openContribution(BuildContext context, int index) {
    final Widget screen = switch (index) {
      0 => const BloodDonorScreen(),
      1 => const BloodRequestScreen(allGroups: true),
      2 => const BloodRequestScreen(urgentOnly: true, allGroups: true),
      _ => const RegisteredUsersScreen(),
    };
    AppNavigator.push(context, screen);
  }

  /// Recent posts: newest REAL requests in a two-column grid (up to 4 on
  /// Home); "View more" opens [RecentPostsScreen] with the full list.
  Widget _buildRecentPosts(BuildContext context) {
    final String languageCode = Localizations.localeOf(context).languageCode;
    final List<BloodRequestModel> posts = context
        .watch<BloodDataProvider>()
        .visibleRequests
        .take(4)
        .toList(growable: false);
    if (posts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: EmptyStateView(
          message: t(
            context,
            'No blood requests yet. Be the first to create one!',
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: posts.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 150,
        ),
        itemBuilder: (BuildContext context, int index) {
          final BloodRequestModel post = posts[index];
          // Flow: a request card -> Post Details (16).
          return RecentPostCard(
            request: post,
            languageCode: languageCode,
            onTap: () => AppNavigator.push(
              context,
              PostDetailsScreen(request: post),
            ),
          );
        },
      ),
    );
  }
}
