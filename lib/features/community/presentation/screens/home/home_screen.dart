import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/blood_groups.dart';
import '../../../../../core/constants/profile_options.dart';
import '../../../../../core/theme/bl_colors.dart';
import '../../../../../core/theme/bl_theme.dart';
import '../../../../../l10n/app_strings.dart';
import '../../../../requests/data/models/blood_request_model.dart';
import '../../../../requests/data/models/donation_record.dart';
import '../../../../auth/presentation/models/user_model.dart';
import '../../../../../core/navigation/app_navigator.dart';
import '../../../../auth/presentation/providers/user_provider.dart';
import '../../../../notifications/data/services/app_prefs.dart';
import '../../../../auth/data/services/auth_service.dart';
import '../../../../requests/data/services/blood_data_provider.dart';
import '../../../../requests/data/services/blood_data_service.dart';
import '../../../../chat/data/services/chat_service.dart';
import '../../../../requests/data/services/donation_service.dart';
import '../../../../notifications/data/services/notification_service.dart';
import '../../../../auth/data/services/user_service.dart';
import '../../../../../core/widgets/bl/bl_banner.dart';
import '../../../../../core/widgets/bl/bl_card.dart';
import '../../../../../core/widgets/bl/bl_chips.dart';
import '../../widgets/donation_age_notice.dart';
import '../../widgets/empty_state_view.dart';
import '../../../../donors/presentation/screens/blood_donor.dart';
import '../../../../requests/presentation/screens/blood_request_screen.dart';
import '../../../../donors/presentation/screens/create_donor_blood_screen.dart';
import '../../../../requests/presentation/screens/create_request.dart';
import '../../../../donors/presentation/screens/emergency_screen.dart';
import '../guide_screen.dart';
import '../../../../requests/presentation/screens/watchlist_screen.dart';
import '../../../../donors/presentation/screens/donor_search_results_screen.dart';
import '../../../../chat/presentation/screens/inbox_screen.dart';
import '../more_screen.dart';
import '../../../../requests/presentation/screens/my_donations_screen.dart';
import '../../../../notifications/presentation/screens/notification_screen.dart';
import '../../../../requests/presentation/screens/post_details_screen.dart';
import '../recent_posts_screen.dart';
import '../search_results_screen.dart';
import '../search_screen.dart';
import '../../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import 'home_content.dart';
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

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver {
  /// Governorate prompt bookkeeping — the sheet is one-time per device.
  int _govPromptAttempts = 0;

  /// T5: null = unknown (hidden); false = persistent verify banner.
  bool? _emailVerified;

  /// T14: beginner-guide card is hidden once opened or dismissed.
  bool _guideDismissed = false;

  /// Stable stream objects (perf round): created once so parent rebuilds
  /// never resubscribe the underlying Firestore listeners.
  late final Stream<int> _unreadNotificationsStream =
      NotificationService.unreadCountStream();
  late final Stream<int> _unreadChatsStream =
      ChatService.unreadConversationsStream();
  late final Stream<List<DonationRecord>> _donationsStream =
      DonationService.donationsStream();
  late final Stream<int> _donationCountStream =
      DonationService.donationCountStream();

  /// Users with no governorate are skipped by governorate-targeted
  /// notifications, so Home asks once (a couple of delayed attempts give
  /// the profile cache/Firestore doc time to arrive first).
  void _maybePromptGovernorate() {
    if (_govPromptAttempts >= 3 || AppPrefs.govPromptShown) return;
    _govPromptAttempts++;
    Future<void>.delayed(
      Duration(milliseconds: _govPromptAttempts == 1 ? 600 : 2500),
      () {
        if (!mounted || AppPrefs.govPromptShown) return;
        if (AppPrefs.profileCache == null) {
          _maybePromptGovernorate(); // profile not loaded yet — retry
          return;
        }
        final String city =
            (context.read<UserProvider>().user.city ?? '').trim();
        if (city.isNotEmpty) {
          AppPrefs.setGovPromptShown();
          return;
        }
        _showGovernorateSheet();
      },
    );
  }

  /// One-time bottom sheet: pick a governorate so blood-request
  /// notifications reach this user. "Not now" dismisses permanently.
  void _showGovernorateSheet() {
    AppPrefs.setGovPromptShown();
    final UserProvider users = context.read<UserProvider>();
    String? selected =
        profileGovernorates.contains(users.user.city) ? users.user.city : null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.bl.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        final BlColors c = sheetContext.bl;
        final TextTheme tt = Theme.of(sheetContext).textTheme;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheet) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      t(context, 'Set your governorate'),
                      style: tt.titleMedium
                          ?.copyWith(color: c.ink, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t(context,
                          'We use your governorate to send you relevant blood request notifications.'),
                      style: tt.bodySmall?.copyWith(color: c.inkMuted),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final String gov in profileGovernorates)
                          BlTagChip(
                            label: gov,
                            selected: selected == gov,
                            onTap: () =>
                                setSheet(() => selected = gov),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextButton(
                            onPressed: () =>
                                Navigator.of(context).pop(),
                            child: Text(t(context, 'Not now')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: c.crimson,
                              foregroundColor: c.onPrimary,
                              minimumSize: const Size.fromHeight(44),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: selected == null
                                ? null
                                : () async {
                                    final String gov = selected!;
                                    Navigator.of(context).pop();
                                    // Only persist the device pref
                                    // when the profile write
                                    // succeeded — otherwise the two
                                    // diverge until next launch.
                                    final bool saved =
                                        await UserService.updateField(
                                      users,
                                      field: 'city',
                                      value: gov,
                                    );
                                    if (saved) {
                                      await AppPrefs.setCity(gov);
                                    }
                                  },
                            child: Text(t(context, 'Save')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybePromptGovernorate();
      _refreshEmailVerification();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check verification whenever the user returns to the app — they
    // may have tapped the link in the mail app.
    if (state == AppLifecycleState.resumed) {
      _refreshEmailVerification();
    }
  }

  /// Reloads `emailVerified` from Firebase; the banner hides itself once
  /// the user verifies. A null result (signed out) leaves state as-is.
  Future<void> _refreshEmailVerification() async {
    final bool? verified = await AuthService.reloadEmailVerified();
    if (!mounted || verified == null) return;
    setState(() => _emailVerified = verified);
  }

  Future<void> _resendVerificationEmail() async {
    final String? error = await AuthService.sendVerificationEmail();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? t(context, 'Verification email resent.')
              : authErrorText(context, error),
        ),
      ),
    );
  }

  Future<void> _checkEmailVerified() async {
    await _refreshEmailVerification();
    if (!mounted) return;
    if (_emailVerified == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Email is already verified.'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(context,
                'Still not verified. Check your spam folder or resend.'),
          ),
        ),
      );
    }
  }

  /// Persistent verify banner under the header — the old gate could be
  /// bypassed by killing the app, so unverified users always see this.
  Widget _buildVerificationBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: BlNoticeBanner(
        icon: Icons.mark_email_read_outlined,
        message: t(context, 'Please verify your email to unlock everything'),
        actionLabel: t(context, 'Resend email'),
        onAction: _resendVerificationEmail,
        secondaryActionLabel: t(context, 'Check again'),
        onSecondaryAction: _checkEmailVerified,
      ),
    );
  }

  /// Donate Blood switch: the ONE write pattern — UserProvider + users doc +
  /// AppPrefs via UserService, then the donors doc via BloodDataProvider.
  /// Both writes are awaited; on failure BOTH are rolled back and the
  /// switch returns to its previous state.
  /// Re-entry guard: two rapid toggles would interleave the user-doc and
  /// donors-doc writes and the loser's rollback could restore the WRONG
  /// previous state, leaving the two docs disagreeing.
  bool _donateToggleBusy = false;

  Future<void> _setDonateAvailability(bool value) async {
    if (_donateToggleBusy) return;
    _donateToggleBusy = true;
    try {
      await _setDonateAvailabilityInner(value);
    } finally {
      _donateToggleBusy = false;
    }
  }

  Future<void> _setDonateAvailabilityInner(bool value) async {
    final UserProvider users = context.read<UserProvider>();
    final BloodDataProvider data = context.read<BloodDataProvider>();
    final UserModel u = users.user;
    // Becoming a donor requires a real blood group — nudge instead of
    // silently writing a wrong 'O+' default.
    if (value && (u.bloodGroup == null || u.bloodGroup!.trim().isEmpty)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              t(context, 'Set your blood group first to become a donor.')),
        ));
      }
      return;
    }
    final bool userOk = await UserService.updateField(
      users,
      field: 'donateBloodEnabled',
      value: value,
    );
    final bool donorOk = userOk
        ? await data.setDonorAvailability(
            available: value,
            name: u.name,
            bloodGroup: u.bloodGroup,
            city: u.city,
            phone: u.mobile,
          )
        : false;
    if (!userOk || !donorOk) {
      // Roll both writes back to the previous state (best effort).
      unawaited(UserService.updateField(
        users,
        field: 'donateBloodEnabled',
        value: !value,
      ));
      unawaited(data.setDonorAvailability(
        available: !value,
        name: u.name,
        bloodGroup: u.bloodGroup,
        city: u.city,
        phone: u.mobile,
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t(context, 'Something went wrong. Try again.')),
        ));
      }
      return;
    }
    // Soft notice only — the toggle is never blocked.
    final int? age = u.age;
    if (value && age != null && age < 18 && mounted) {
      await showDonationAgeNotice(context);
    }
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
        extendBody: true,
        backgroundColor: c.background,
        body: RefreshIndicator(
          onRefresh: () async {
            context.read<BloodDataProvider>().retry();
            await Future<void>.delayed(
                const Duration(milliseconds: 300));
          },
          child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ValueListenableBuilder<bool>(
                valueListenable: AppPrefs.notificationsEnabledListenable,
                builder: (BuildContext context, bool notifyOn, Widget? _) {
                  return StreamBuilder<int>(
                stream: _unreadNotificationsStream,
                initialData: 0,
                builder: (BuildContext context, AsyncSnapshot<int> snap) {
                  return StreamBuilder<int>(
                    stream: _unreadChatsStream,
                    initialData: 0,
                    builder: (BuildContext context,
                        AsyncSnapshot<int> chatSnap) {
                  return HomeHeader(
                user: user,
                // Flow: "Search Blood" bar -> Search (24); a submitted query
                // opens the results list (27) filtered by that query.
                // Typing never navigates — only the keyboard search action.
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
                messageBadgeCount: chatSnap.data ?? 0,
                onDonateChanged: _setDonateAvailability,
                  );
                    },
                  );
                },
                  );
                },
              ),
              // T5: unverified accounts get a persistent banner — the
              // verification gate alone could be bypassed by killing
              // the app before it completed.
              if (_emailVerified == false) ...<Widget>[
                const SizedBox(height: 16),
                _buildVerificationBanner(context),
              ],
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
              // Emergency SOS entry — red card opens the SOS center.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildSosCard(context),
              ),
              const SizedBox(height: 24),
              // Saved searches entry — opens the watchlist (F8).
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildWatchCard(context),
              ),
              // T14: first-time beginner guide entry — gone after seen.
              if (!AppPrefs.guideSeen && !_guideDismissed) ...<Widget>[
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildGuideCard(context),
                ),
              ],
              // Eligibility reminder — appears once the 90-day countdown
              // completes after the donor's latest donation (F13).
              _buildReminderSlot(context, user),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                // T12: each data section watches BloodDataProvider in its
                // OWN build — a donors/requests snapshot rebuilds only
                // that small widget, never the whole Home column.
                child: _StatsRowSection(
                  donationCountStream: _donationCountStream,
                ),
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
                child: _BloodSupplySection(user: user),
              ),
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
                child: _RecentlyViewedSection(),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: HomeSectionHeader(title: 'Our contribution'),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _ContributionSection(
                  onTileTap: _openContribution,
                ),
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
              const _RecentPostsSection(),
              const SizedBox(height: 16),
              const _AllCaughtUpNote(),
              const SizedBox(height: 24),
            ],
          ),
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

  /// Red SOS entry card: opens the Emergency center (call 123, emergency
  /// contact, share location, nearest blood banks).
  Widget _buildSosCard(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(BlTheme.radiusCard),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            AppNavigator.push(context, const EmergencyScreen()),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: <Color>[c.crimson, c.oxblood],
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.onPrimary.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.emergency_outlined,
                    color: c.onPrimary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      t(context, 'Emergency SOS'),
                      style: tt.titleSmall?.copyWith(
                        color: c.onPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      t(context, 'Call 123 or share your location'),
                      style: tt.bodySmall?.copyWith(
                        color: c.onPrimary.withValues(alpha: 0.9),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  color: c.onPrimary.withValues(alpha: 0.9)),
            ],
          ),
        ),
      ),
    );
  }

  /// Slim entry card to the saved-searches watchlist (F8).
  Widget _buildWatchCard(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return BlCard(
      onTap: () =>
          AppNavigator.push(context, const WatchlistScreen()),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.bookmark_outline,
                color: c.crimson, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t(context, 'Saved searches'),
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  t(context,
                      'Get notified when matching requests appear'),
                  style: tt.bodySmall?.copyWith(color: c.hint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_left
                : Icons.chevron_right,
            color: c.hint,
          ),
        ],
      ),
    );
  }

  /// T14: beginner-guide entry card — shown to first-time users until the
  /// guide is opened or dismissed; both actions mark it seen.
  Widget _buildGuideCard(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return BlCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.menu_book_outlined,
                color: c.crimson, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t(context, 'New to Blood Link?'),
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  t(context, 'How donating works — 4 quick steps'),
                  style: tt.bodySmall?.copyWith(color: c.hint),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: c.hint),
            tooltip: t(context, 'Dismiss'),
            onPressed: () {
              AppPrefs.markGuideSeen();
              setState(() => _guideDismissed = true);
            },
          ),
          IconButton(
            icon: Icon(Icons.arrow_forward_ios,
                size: 16, color: c.crimson),
            tooltip: t(context, 'How donating works'),
            onPressed: () {
              AppPrefs.markGuideSeen();
              AppNavigator.push(
                  context, const BeginnerGuideScreen());
            },
          ),
        ],
      ),
    );
  }

  /// Donation-eligibility reminder (F13): once the latest donation is
  /// 90+ days old the card invites the donor back with a shortcut to
  /// requests matching their blood group (city scope is already the
  /// profile governorate inside BloodRequestScreen).
  Widget _buildReminderSlot(BuildContext context, UserModel user) {
    final String? group = user.bloodGroup?.trim();
    if (group == null || group.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<List<DonationRecord>>(
      stream: _donationsStream,
      builder: (BuildContext context,
          AsyncSnapshot<List<DonationRecord>> snap) {
        // Stream error -> hide the card (same as empty): the reminder is
        // a nicety, not worth an error state on the home feed.
        if (snap.hasError) return const SizedBox.shrink();
        final List<DonationRecord> donations = snap.data ??
            const <DonationRecord>[];
        if (donations.isEmpty) return const SizedBox.shrink();
        // "Latest donation" must not rely on stream ordering — take the
        // max explicitly so a re-ordered stream can't compute the
        // cooldown from the wrong record.
        DateTime? latest;
        for (final DonationRecord d in donations) {
          final DateTime? at = d.createdAt;
          if (at != null && (latest == null || at.isAfter(latest))) {
            latest = at;
          }
        }
        if (latest == null) return const SizedBox.shrink();
        final int daysLeft = MyDonationsScreen.daysUntilEligible(latest);
        // U1: countdown widget while the donor is close to eligible
        // again (last 14 days of the 90-day window).
        if (daysLeft > 14) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: daysLeft == 0
              ? _buildReminderCard(context, group)
              : _buildCountdownCard(context, daysLeft),
        );
      },
    );
  }

  /// U1: "eligible again in X days" countdown card shown during the
  /// last two weeks of the donation cooldown.
  Widget _buildCountdownCard(BuildContext context, int daysLeft) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return BlCard(
      color: c.badgeInfoBg,
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.badgeInfoFg.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.hourglass_top,
                color: c.badgeInfoFg, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${t(context, 'You can donate again in')} $daysLeft ${t(context, daysLeft == 1 ? 'day' : 'days')}',
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  t(context, 'Almost eligible — thank you for donating'),
                  style: tt.bodySmall?.copyWith(color: c.inkMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard(BuildContext context, String group) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return BlCard(
      color: c.badgeOpenBg,
      onTap: () => AppNavigator.push(
        context,
        BloodRequestScreen(initialGroup: group),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.badgeOpenFg.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.favorite_outline,
                color: c.badgeOpenFg, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t(context, 'You are eligible to donate again'),
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  t(context,
                      'Patients may need your blood group — see open requests'),
                  style: tt.bodySmall?.copyWith(color: c.inkMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_left
                : Icons.chevron_right,
            color: c.hint,
          ),
        ],
      ),
    );
  }

  /// Routes each tappable "Our Contribution" tile to its live list:
  /// donors / requests / urgent. Index 3 (Users) is display-only.
  void _openContribution(BuildContext context, int index) {
    final Widget? screen = switch (index) {
      0 => const BloodDonorScreen(),
      1 => const BloodRequestScreen(allGroups: true),
      2 => const BloodRequestScreen(urgentOnly: true, allGroups: true),
      _ => null,
    };
    if (screen == null) return;
    AppNavigator.push(context, screen);
  }

}

/// T12: stats row — watches [BloodDataProvider] in its OWN build so a
/// donors/requests snapshot rebuilds only this card, never the whole
/// Home column. [donationCountStream] is the screen's stable stream.
class _StatsRowSection extends StatelessWidget {
  const _StatsRowSection({required this.donationCountStream});

  final Stream<int> donationCountStream;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final bool ready = data.statsReady;

    Widget divider() => Container(
          width: 1,
          height: 44,
          color: c.divider,
        );

    Widget stat(String value, String label, {VoidCallback? onTap}) {
      final Widget content = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            value,
            style: tt.titleMedium?.copyWith(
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
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: content,
          ),
        ),
      );
    }

    return BlCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      borderColor: c.fieldBorder,
      child: Row(
        children: <Widget>[
          stat(ready ? '${data.availableDonorsCount}' : '—', 'Donors'),
          divider(),
          stat(ready ? '${data.openRequestsCount}' : '—', 'Requests'),
          divider(),
          Expanded(
            child: InkWell(
              onTap: () =>
                  AppNavigator.push(context, const CreateRequestScreen()),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.add,
                        size: 18,
                        color: c.crimson,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      t(context, 'Create post'),
                      style: tt.labelSmall?.copyWith(color: c.hint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
          divider(),
          // "Blood given" = real completed donations (users/{uid}/donations),
          // not donor-profile entries.
          StreamBuilder<int>(
            stream: donationCountStream,
            initialData: 0,
            builder: (BuildContext context, AsyncSnapshot<int> snap) =>
                stat('${snap.data ?? 0}', 'Blood given'),
          ),
        ],
      ),
    );
  }
}

/// T12: "BLOOD SUPPLY - city" card — watches [BloodDataProvider] in its
/// own build. One capsule per blood group whose liquid level is the LIVE
/// count of available donors for that group (count / 10, capped at full,
/// minimum sliver). Crimson = enough supply (>= 3 donors), amber = low.
/// Status chip: LOW / MEDIUM / GOOD.
class _BloodSupplySection extends StatelessWidget {
  const _BloodSupplySection({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = this.user;

    // Governorate scope comes from the USER DOCUMENT (Firestore-synced),
    // not device-local prefs — two devices on the same account always see
    // the same counts. AppPrefs is only a fallback for a missing profile.
    String governorate = (user.city ?? '').trim();
    if (governorate.isEmpty) {
      governorate = (AppPrefs.city ?? '').trim();
    }
    // Scope is stored on the USER DOCUMENT (T1) — every device signed
    // into the same account shows the same selection and therefore the
    // same live counts. With no governorate set only "All Egypt" works.
    final bool supplyAll = user.supplyScopeAll;
    final bool allEgypt = supplyAll || governorate.isEmpty;
    // Normalize through cityKey — donor cities may be stored in
    // Arabic/legacy spellings that raw lowercase compare would miss.
    final String govKey = BloodDataService.cityKey(governorate);
    final String scopeLabel =
        allEgypt ? t(context, 'All Egypt') : governorate;

    // Live per-group counts of available donors in the selected scope —
    // computed from the same Firestore donors stream the results screen
    // reads, so capsule numbers and tapped-through lists always agree.
    final Map<String, int> counts = <String, int>{
      for (final String g in bloodGroups) g: 0,
    };
    for (final d in data.donors) {
      if (!d.available) continue;
      if (!allEgypt &&
          BloodDataService.cityKey(d.city) != govKey) {
        continue;
      }
      if (counts.containsKey(d.bloodGroup)) {
        counts[d.bloodGroup] = counts[d.bloodGroup]! + 1;
      }
    }

    // Status: LOW if any group < 2, MEDIUM if all >= 2 but some < 3,
    // GOOD otherwise.
    final int minCount = counts.values.reduce((a, b) => a < b ? a : b);
    final bool allHealthy = counts.values.every((int n) => n >= 3);
    final String level = minCount < 2
        ? 'LOW'
        : allHealthy
            ? 'GOOD'
            : 'MEDIUM';
    final (Color levelColor, Color levelBg) = switch (level) {
      'LOW' => (c.badgeUrgentFg, c.badgeUrgentBg),
      'GOOD' => (c.badgeOpenFg, c.badgeOpenBg),
      _ => (c.badgeVerifiedFg, c.badgeVerifiedBg),
    };

    return BlCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      borderColor: c.fieldBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${t(context, 'Blood supply').toUpperCase()} · ${scopeLabel.toUpperCase()}',
                  style: tt.labelMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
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
          const SizedBox(height: 10),
          // Scope switch: "My governorate" / "All Egypt".
          Row(
            children: <Widget>[
              Expanded(
                child: _ScopeChip(
                  label: t(context, 'My governorate'),
                  selected: !allEgypt,
                  onTap: () => UserService.updateField(
                    context.read<UserProvider>(),
                    field: 'supplyScopeAll',
                    value: false,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ScopeChip(
                  label: t(context, 'All Egypt'),
                  selected: allEgypt,
                  onTap: governorate.isEmpty
                      ? null
                      : () => UserService.updateField(
                            context.read<UserProvider>(),
                            field: 'supplyScopeAll',
                            value: true,
                          ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Counts/capsules/labels stay LTR so A+..O- never mirror in Arabic;
          // the row itself still mirrors its slot order via Directionality.
          Row(
            children: <Widget>[
              for (int i = 0; i < bloodGroups.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _SupplyCapsule(
                    group: bloodGroups[i],
                    count: counts[bloodGroups[i]]!,
                    governorate: allEgypt ? null : governorate,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// T12: "Recently viewed" rows — watches [BloodDataProvider] in its own
/// build (requests the user actually opened, resolved live).
class _RecentlyViewedSection extends StatelessWidget {
  const _RecentlyViewedSection();

  @override
  Widget build(BuildContext context) {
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
}

/// T12: "Our Contribution" — 4 live tiles (Donors / Requests / Urgent /
/// Users) watching [BloodDataProvider] in its own build.
class _ContributionSection extends StatelessWidget {
  const _ContributionSection({required this.onTileTap});

  /// Routes a tile index to its live list (see _HomeScreenState).
  final void Function(BuildContext context, int index) onTileTap;

  @override
  Widget build(BuildContext context) {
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
              // Same filtered counts the stats row uses — raw list
              // lengths included unavailable donors and closed requests.
              data.availableDonorsCount,
              data.visibleRequests.length,
              data.urgentRequestsCount,
              data.usersCount,
            ]
          : const <int>[],
      '—',
    );
    // Each tile opens its own live list. The Users tile is display-only —
    // it must NOT open a list of registered users.
    Widget tile(int index) => Expanded(
          child: ContributionTile(
            item: items[index],
            onTap: index == 3 ? null : () => onTileTap(context, index),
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
}

/// T12: "Recent posts" two-column grid (up to 4) watching
/// [BloodDataProvider] in its own build; "View more" opens the full list.
class _RecentPostsSection extends StatelessWidget {
  const _RecentPostsSection();

  @override
  Widget build(BuildContext context) {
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

/// T12: the "You're all caught up" footnote — a tiny consumer of
/// [BloodDataProvider] so it never forces a Home-wide rebuild.
class _AllCaughtUpNote extends StatelessWidget {
  const _AllCaughtUpNote();

  @override
  Widget build(BuildContext context) {
    if (context
        .watch<BloodDataProvider>()
        .visibleRequests
        .isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: Text(
          t(context, "You're all caught up"),
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(color: context.bl.hint),
        ),
      ),
    );
  }
}

/// Compact selectable chip for the Blood Supply scope switch.
class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.primarySoft : c.field,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? c.crimson : c.fieldBorder,
            ),
          ),
          child: Text(
            label,
            style: tt.labelSmall?.copyWith(
              color: selected ? c.crimson : c.inkMuted,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

/// One blood-supply capsule: live donor count above a rounded liquid
/// container, group label below. Tap opens that group's donor results
/// in the SAME governorate scope the count was computed with.
class _SupplyCapsule extends StatelessWidget {
  const _SupplyCapsule({
    required this.group,
    required this.count,
    this.governorate,
  });

  final String group;
  final int count;

  /// Governorate scope for the results screen; null = all of Egypt.
  final String? governorate;

  static const double _capsuleHeight = 104;
  static const double _minSliver = 8;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool healthy = count >= 3;
    final double fraction = (count / 10).clamp(0.0, 1.0);
    final double fillHeight =
        (_minSliver + (_capsuleHeight - _minSliver) * fraction)
            .clamp(_minSliver, _capsuleHeight);

    return Semantics(
      button: true,
      label: '$group, $count ${t(context, 'donors')}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => AppNavigator.push(
          context,
          DonorSearchResultsScreen(
            bloodGroup: group,
            governorate: governorate,
          ),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '$count',
                  style: tt.titleMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: _capsuleHeight,
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.fieldBorder),
                ),
                clipBehavior: Clip.antiAlias,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    height: fillHeight,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: healthy
                          ? LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[c.crimson, c.oxblood],
                            )
                          : null,
                      color: healthy ? null : c.amber,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  group,
                  style: tt.labelSmall?.copyWith(
                    color: c.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
