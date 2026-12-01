import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_version.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import 'home/home_screen.dart';
import 'home/widgets/home_bottom_nav.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step2_screen.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step3_screen.dart';
import 'search_screen.dart';
import '../widgets/more_menu_list.dart';
import '../../../account/presentation/widgets/user_avatar.dart';

/// More tab (design 29.1 expanded / 29.2 collapsed): a profile header that
/// collapses on scroll into a compact row with an "Edit profile" action,
/// followed by the menu list and the version footer.
class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  final ScrollController _scroll = ScrollController();

  static const double _expandedHeight = 240;
  static const double _collapsedHeight = 64;

  double get _headerHeight {
    if (!_scroll.hasClients) return _expandedHeight;
    final double offset = _scroll.offset.clamp(0.0, _expandedHeight);
    return _expandedHeight - offset;
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  /// Rebuild throttle: the header collapse only needs ~60fps, but
  /// setState per scroll PIXEL rebuilt the whole CustomScrollView far
  /// more often than that on high-refresh displays.
  DateTime _lastScrollBuild = DateTime.fromMillisecondsSinceEpoch(0);

  void _onScroll() {
    final DateTime now = DateTime.now();
    // Always rebuild at the scroll bounds so the header can't stick
    // mid-collapse when the final event lands inside the throttle window.
    final bool atBound = !_scroll.hasClients ||
        _scroll.offset <= 0 ||
        _scroll.offset >= _scroll.position.maxScrollExtent;
    if (!atBound &&
        (now.difference(_lastScrollBuild) <
                const Duration(milliseconds: 16) ||
            !mounted)) {
      return;
    }
    _lastScrollBuild = now;
    setState(() {});
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _openProfileEdit() {
    AppNavigator.push(
      context,
      const ProfileSetupStep1Screen(isEdit: true),
    );
  }

  /// Opens the profile-setup step that fills the first missing group.
  void _openMissingProfileStep(int step) {
    final Widget screen = switch (step) {
      2 => const ProfileSetupStep2Screen(isEdit: true),
      3 => const ProfileSetupStep3Screen(isEdit: true),
      _ => const ProfileSetupStep1Screen(isEdit: true),
    };
    AppNavigator.push(context, screen);
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final user = context.watch<UserProvider>().user;
    final String name = user.name.trim().isEmpty
        ? t(context, 'User name')
        : user.name;
    final String city = user.city?.trim() ?? '';
    final String country = user.country?.trim() ?? '';
    final String bloodGroup = (user.bloodGroup ?? '').trim();

    final String location = <String>[
      if (city.isNotEmpty) city,
      if (country.isNotEmpty) country,
    ].join(', ');
    final String subtitle = location.isNotEmpty
        ? location
        : (bloodGroup.isEmpty
            ? ''
            : '${t(context, 'Blood group')}: $bloodGroup');
    final String collapsedSub = <String>[
      if (bloodGroup.isNotEmpty) bloodGroup,
      if (city.isNotEmpty) city,
    ].join(' · ');

    final double h = _headerHeight.clamp(_collapsedHeight, _expandedHeight);
    final double t01 =
        ((_expandedHeight - h) / (_expandedHeight - _collapsedHeight))
            .clamp(0.0, 1.0);

    return Scaffold(
        extendBody: true,
      backgroundColor: c.background,
      body: SafeArea(
        child: CustomScrollView(
          controller: _scroll,
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: SizedBox(
                height: h,
                child: Stack(
                  children: <Widget>[
                    // Expanded profile card (29.1).
                    Positioned.fill(
                      child: Opacity(
                        opacity: 1 - t01,
                        child: IgnorePointer(
                          ignoring: t01 > 0.5,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                            child: Row(
                              children: <Widget>[
                                GestureDetector(
                                  onTap: _openProfileEdit,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: c.surface,
                                      shape: BoxShape.circle,
                                    ),
                                    child: UserAvatar(
                                      size: 84,
                                      avatarUrl: user.avatarUrl,
                                      avatarPath: user.avatarPath,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        name,
                                        style: tt.titleLarge?.copyWith(
                                          color: c.ink,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (subtitle.isNotEmpty) ...<Widget>[
                                        const SizedBox(height: 4),
                                        Text(
                                          subtitle,
                                          style: tt.bodyMedium?.copyWith(
                                            color: c.inkMuted,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                      const SizedBox(height: 10),
                                      // Profile completeness meter — live
                                      // from the real profile fields.
                                      Semantics(
                                        button: user.missingProfileStep > 0,
                                        label: t(context,
                                            'Profile completeness'),
                                        child: InkWell(
                                          onTap: user.missingProfileStep > 0
                                              ? () => _openMissingProfileStep(
                                                  user.missingProfileStep)
                                              : null,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Padding(
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    vertical: 2),
                                            child: Row(
                                              children: <Widget>[
                                                Expanded(
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius
                                                            .circular(4),
                                                    child: LinearProgressIndicator(
                                                      value: user
                                                              .completenessPercent /
                                                          100,
                                                      minHeight: 6,
                                                      backgroundColor:
                                                          c.fieldBorder,
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                              Color>(
                                                        c.crimson,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  '${user.completenessPercent}%',
                                                  style: tt.labelSmall
                                                      ?.copyWith(
                                                    color: c.hint,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Collapsed row (29.2).
                    Positioned.fill(
                      child: Opacity(
                        opacity: t01,
                        child: IgnorePointer(
                          ignoring: t01 < 0.5,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                            ),
                            child: Row(
                              children: <Widget>[
                                GestureDetector(
                                  onTap: _openProfileEdit,
                                  child: UserAvatar(
                                    size: 44,
                                    avatarUrl: user.avatarUrl,
                                    avatarPath: user.avatarPath,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        name,
                                        style: tt.titleMedium?.copyWith(
                                          color: c.ink,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (collapsedSub.isNotEmpty)
                                        Text(
                                          collapsedSub,
                                          style: tt.bodySmall?.copyWith(
                                            color: c.hint,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                    ],
                                  ),
                                ),
                                InkWell(
                                  onTap: _openProfileEdit,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      t(context, 'Edit profile'),
                                      style: tt.labelLarge?.copyWith(
                                        color: c.crimson,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const MoreMenuList(),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      'BLOODLINK · V$kAppVersion',
                      style: tt.labelSmall?.copyWith(color: c.hint),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: HomeBottomNav(
        selectedIndex: 2,
        onItemSelected: (int index) {
          // Bottom navigation goes to 14.2 Home, 24 Search, 29 More.
          if (index == 0) {
            AppNavigator.pushReplacement(
              context,
              const HomeScreen(),
            );
          } else if (index == 1) {
            AppNavigator.pushReplacement(
              context,
              const SearchScreen(),
            );
          }
        },
      ),
    );
  }
}
