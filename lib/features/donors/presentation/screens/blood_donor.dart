import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/profile_options.dart';
import '../../../../features/requests/data/core/donor_model.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../features/auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/navigation/home_tabs.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../../../features/notifications/data/services/app_prefs.dart';
import '../../../../features/requests/data/services/blood_data_provider.dart';
import '../../../../features/requests/data/services/blood_data_service.dart';
import '../../../../features/notifications/data/services/notification_service.dart';
import '../../../../features/auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';
import '../../../../features/community/presentation/widgets/list_status_view.dart';
import '../../../../core/widgets/option_picker_screen.dart';
import '../../../../features/community/presentation/widgets/paged_list_view.dart';
import 'create_donor_blood_screen.dart';
import '../../../../features/community/presentation/screens/guide_screen.dart';
import '../../../../features/community/presentation/screens/home/widgets/home_bottom_nav.dart';
import '../../../../features/account/presentation/screens/profile_details.dart';
import '../../../../features/account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';

/// Blood donor list (flow 19): directory header, city + group filter
/// pills, live "N donors found" count with a sort control, and donor
/// cards that open the donor's User Profile.
class BloodDonorScreen extends StatefulWidget {
  const BloodDonorScreen({super.key});

  @override
  State<BloodDonorScreen> createState() => _BloodDonorScreenState();
}

class _BloodDonorScreenState extends State<BloodDonorScreen> {
  /// Stable stream (perf round).
  late final _unreadCountStream = NotificationService.unreadCountStream();
  String _bloodGroup = 'B+';
  late String _city;
  bool _favouritesOnly = false;
  int _refreshKey = 0;

  @override
  void initState() {
    super.initState();
    // Default scope = the governorate on the user document (Firestore-
    // synced, identical on every device); AppPrefs is only a fallback.
    // Same guard as BloodRequestScreen: a stale free-text profile city
    // (older versions allowed typing) must not silently filter the list
    // to empty or leave the picker without a valid selection.
    final String? profileCity =
        context.read<UserProvider>().user.city?.trim();
    String fallback = AppPrefs.city ?? '';
    // A stale non-governorate prefs value (e.g. a free-text city) would
    // leave the dropdown with no matching option and silently filter to
    // an empty list — only accept real governorate names.
    if (fallback.isNotEmpty &&
        !profileGovernorates.contains(fallback)) {
      fallback = '';
    }
    final String profileCandidate =
        (profileCity != null && profileCity.isNotEmpty) ? profileCity : '';
    _city = profileCandidate.isNotEmpty &&
            profileGovernorates.contains(profileCandidate)
        ? profileCandidate
        : fallback;
  }

  /// Governorate scope picker: "All governorates" or one governorate.
  /// Local view filter only — never rewrites the profile governorate.
  void _pickGovernorate() {
    final String allLabel = t(context, 'All governorates');
    AppNavigator.push(
      context,
      OptionPickerScreen(
        title: t(context, 'Governorate'),
        options: <String>[allLabel, ...profileGovernorates],
        confirmLabel: t(context, 'Select'),
        initialSelection: _city.isEmpty ? allLabel : _city,
        onConfirm: (String value) {
          setState(() => _city = value == allLabel ? '' : value);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  List<DonorModel> _donors(BloodDataProvider data, UserModel user) {
    final List<DonorModel> filtered = data.donors
        .where((DonorModel d) =>
            d.bloodGroup == _bloodGroup &&
            d.available &&
            (!_favouritesOnly ||
                (d.ownerId != null &&
                    user.favourites.contains(d.ownerId))) &&
            (_city.isEmpty ||
                BloodDataService.cityKey(d.city) ==
                    BloodDataService.cityKey(_city)))
        .toList(growable: false);
    // "Nearest" = donors in the selected city first, then the rest.
    if (_city.isNotEmpty) {
      final String cityKey = BloodDataService.cityKey(_city);
      filtered.sort((DonorModel a, DonorModel b) {
        final bool aHere = BloodDataService.cityKey(a.city) == cityKey;
        final bool bHere = BloodDataService.cityKey(b.city) == cityKey;
        return aHere == bHere ? 0 : (aHere ? -1 : 1);
      });
    }
    return filtered;
  }

  void _pickBloodGroup() {
    AppNavigator.push(
      context,
      OptionPickerScreen(
        title: t(context, 'Blood Group'),
        options: BloodDataProvider.bloodGroups,
        confirmLabel: t(context, 'Select'),
        initialSelection: _bloodGroup,
        onConfirm: (String group) {
          setState(() => _bloodGroup = group);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final List<DonorModel> donors = _donors(data, user);
    final String place =
        _city.isEmpty ? t(context, 'All governorates') : _city;

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            StreamBuilder<int>(
              stream: _unreadCountStream,
              initialData: 0,
              builder: (context, snapshot) => BlDirectoryHeader(
                title: t(context, 'Donors'),
                user: user,
                badgeCount: snapshot.data ?? 0,
                onAvatarTap: () => AppNavigator.push(
                  context,
                  const ProfileSetupStep1Screen(isEdit: true),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  BlFilterPill(
                    label: place,
                    icon: Icons.place_outlined,
                    onTap: _pickGovernorate,
                  ),
                  BlFilterPill(
                    label: '$_bloodGroup ${t(context, 'Blood')}',
                    icon: Icons.bloodtype_outlined,
                    onTap: _pickBloodGroup,
                    selected: true,
                  ),
                  BlFilterPill(
                    label: t(context, 'Favourites'),
                    icon: Icons.star_outline,
                    selected: _favouritesOnly,
                    onTap: () =>
                        setState(() => _favouritesOnly = !_favouritesOnly),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${donors.length} ${t(context, 'donors found')} ${_city.isEmpty ? '' : place}'.trim(),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: c.hint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // Static indicator, not a control: donor ordering is
                  // always city-first ("nearest"), so a swap-vert icon
                  // implied a sort menu that doesn't exist.
                  BlFilterPill(
                    label: t(context, 'Nearest'),
                    selected: true,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListStatusView(
                loading: data.isLoading,
                error: data.hasError,
                onRetry: data.retry,
                child: RefreshIndicator(
                  onRefresh: () async {
                    setState(() => _refreshKey++);
                    data.retry();
                    await Future<void>.delayed(
                        const Duration(milliseconds: 300));
                  },
                  child: donors.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: <Widget>[
                            const SizedBox(height: 80),
                            EmptyStateView(
                              message: t(
                                context,
                                _favouritesOnly
                                    ? 'No favourite donors yet. Star a donor to save them here.'
                                    : 'No donors yet. Be the first to donate!',
                              ),
                              actionLabel: _favouritesOnly
                                  ? null
                                  : t(context, 'Create Donor'),
                              onAction: _favouritesOnly
                                  ? null
                                  : () => AppNavigator.push(
                                        context,
                                        const CreateDonorBloodScreen(),
                                      ),
                              // T14: guide reachable from empty states.
                              secondaryActionLabel:
                                  t(context, 'How donating works'),
                              onSecondaryAction: () =>
                                  AppNavigator.push(context,
                                      const BeginnerGuideScreen()),
                            ),
                          ],
                        )
                      : PagedListView(
                          resetKey: _refreshKey,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                              16, 12, 16, 120),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: donors.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final DonorModel donor = donors[index];
                            return BlDonorCard(
                              name: donor.name,
                              bloodGroup: donor.bloodGroup,
                              city: donor.city,
                              phone: donor.phoneNumber,
                              available: donor.available,
                              isFavourite: donor.ownerId != null &&
                                  user.favourites
                                      .contains(donor.ownerId),
                              onFavouriteTap: donor.ownerId == null
                                  ? null
                                  : () => UserService
                                      .toggleFavouriteWithNotice(
                                    context.read<UserProvider>(),
                                    donor.ownerId!,
                                  ),
                              lastDonationAt: donor.lastDonationAt,
                              // Flow: donor card -> that donor's
                              // User Profile.
                              onTap: () => AppNavigator.push(
                                context,
                                ProfileDetailsScreen(
                                  subject: BloodDataService.donorSubject(
                                    donor,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: HomeBottomNav(
        selectedIndex: 1,
        onItemSelected: (int index) => goToHomeTab(context, index),
      ),
    );
  }
}
