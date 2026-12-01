import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../requests/data/services/blood_data_service.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../../auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_chips.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import 'home/widgets/blood_group_chip.dart';
import 'home/widgets/home_bottom_nav.dart';
import 'home/home_screen.dart';
import 'more_screen.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';
import '../../../account/presentation/screens/profile_details.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import '../../../donors/presentation/screens/donor_search_results_screen.dart';
import 'search_results_screen.dart';
import 'tag_detail_screen.dart';
import '../../../../core/widgets/option_picker_screen.dart';

/// Search tab (flow 24/27): themed search field, blood-group grid, best
/// tags, recent requests and a recent donor — all wired to live data.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.initialQuery});

  /// Prefills the search field — used when returning from a results screen
  /// so the query is kept.
  final String? initialQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  /// Stable stream (perf round): created once so rebuilds never
  /// resubscribe the badge listener.
  late final _unreadCountStream = NotificationService.unreadCountStream();
  late final TextEditingController _controller;

  /// U2 combined filter bar: blood group + governorate + urgent + tag,
  /// applied live to the request list below.
  String? _filterGroup;
  String? _filterGov;
  bool _filterUrgent = false;
  String? _filterTag;

  void _pickGroup() {
    AppNavigator.push(
      context,
      OptionPickerScreen(
        title: t(context, 'Blood Group'),
        options: <String>[t(context, 'All'), ...BloodDataProvider.bloodGroups],
        confirmLabel: t(context, 'Select'),
        initialSelection: _filterGroup ?? t(context, 'All'),
        onConfirm: (String v) {
          setState(() =>
              _filterGroup = v == t(context, 'All') ? null : v);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  void _pickGovernorate() {
    AppNavigator.push(
      context,
      OptionPickerScreen(
        title: t(context, 'Governorate'),
        options: profileGovernorates,
        confirmLabel: t(context, 'Select'),
        initialSelection: _filterGov,
        onConfirm: (String v) {
          setState(() => _filterGov = v);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  void _pickTag() {
    final List<String> tags =
        context.read<BloodDataProvider>().bestTags;
    if (tags.isEmpty) return;
    AppNavigator.push(
      context,
      OptionPickerScreen(
        title: t(context, 'Tags'),
        options: tags,
        confirmLabel: t(context, 'Select'),
        initialSelection: _filterTag,
        onConfirm: (String v) {
          setState(() => _filterTag = v);
          Navigator.of(context).maybePop();
        },
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final UserModel user = context.watch<UserProvider>().user;
    final String languageCode =
        Localizations.localeOf(context).languageCode;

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
                title: t(context, 'Search'),
                user: user,
                badgeCount: snapshot.data ?? 0,
                showBack: false,
                onAvatarTap: () => AppNavigator.push(
                  context,
                  const ProfileSetupStep1Screen(isEdit: true),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  BlSearchBar(
                    controller: _controller,
                    hint: t(context, 'Search Blood'),
                    // Typing never navigates — only the keyboard search
                    // action opens the results screen.
                    onSubmitted: (String query) => AppNavigator.push(
                      context,
                      SearchResultsScreen(query: query),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _FilterBar(
                    group: _filterGroup,
                    gov: _filterGov,
                    urgent: _filterUrgent,
                    tag: _filterTag,
                    onGroup: _pickGroup,
                    onGov: _pickGovernorate,
                    onUrgent: () =>
                        setState(() => _filterUrgent = !_filterUrgent),
                    onTag: _pickTag,
                    onClear: () => setState(() {
                      _filterGroup = null;
                      _filterGov = null;
                      _filterUrgent = false;
                      _filterTag = null;
                    }),
                  ),
                  const SizedBox(height: 20),
                  _SectionLabel(t(context, 'Blood Group')),
                  const SizedBox(height: 10),
                  _BloodGroupGrid(),
                  const SizedBox(height: 20),
                  _SectionLabel(t(context, 'Best Tags')),
                  const SizedBox(height: 10),
                  _TagRow(),
                  const SizedBox(height: 24),
                  _SectionLabel(t(context, 'Recent Blood Request')),
                  const SizedBox(height: 10),
                  _RequestList(
                    languageCode: languageCode,
                    group: _filterGroup,
                    gov: _filterGov,
                    urgentOnly: _filterUrgent,
                    tag: _filterTag,
                  ),
                  const SizedBox(height: 24),
                  _SectionLabel(t(context, 'Recent Blood Donor')),
                  const SizedBox(height: 10),
                  _DonorRow(group: _filterGroup, gov: _filterGov),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: HomeBottomNav(
        selectedIndex: 1,
        onItemSelected: (int index) {
          // Bottom navigation -> Home (14.2) / Search / More (29).
          // pushReplacement keeps tabs from stacking duplicates.
          switch (index) {
            case 0:
              AppNavigator.pushReplacement(context, const HomeScreen());
            case 2:
              AppNavigator.pushReplacement(context, const MoreScreen());
          }
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .titleSmall
          ?.copyWith(
            color: context.bl.ink,
            fontWeight: FontWeight.w800,
          ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _BloodGroupGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 0.72,
      children: <Widget>[
        for (final String label in BloodDataProvider.bloodGroups)
          BloodGroupChip(
            label: label,
            // Flow: a blood-group chip opens the donor results list (25).
            onTap: () => AppNavigator.push(
              context,
              DonorSearchResultsScreen(bloodGroup: label),
            ),
          ),
      ],
    );
  }
}

class _TagRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // All tags (not just the top-3 bestTags) in a horizontal row, each
    // chip carrying its real request count.
    final List<({String title, int count})> tags =
        context.watch<BloodDataProvider>().allTags;
    if (tags.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tags.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int i) {
          final ({String title, int count}) tag = tags[i];
          return BlTagChip(
            label: '${tag.title} (${tag.count})',
            // Flow: tag chip -> Tag results (39).
            onTap: () => AppNavigator.push(
              context,
              TagDetailScreen(tag: tag.title),
            ),
          );
        },
      ),
    );
  }
}

/// U2: combined filter bar — group / governorate / urgent / tag chips
/// that apply live to the request list. A clear button resets all.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.group,
    required this.gov,
    required this.urgent,
    required this.tag,
    required this.onGroup,
    required this.onGov,
    required this.onUrgent,
    required this.onTag,
    required this.onClear,
  });

  final String? group;
  final String? gov;
  final bool urgent;
  final String? tag;
  final VoidCallback onGroup;
  final VoidCallback onGov;
  final VoidCallback onUrgent;
  final VoidCallback onTag;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final bool active =
        group != null || gov != null || urgent || tag != null;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        _filterChip(
          context,
          icon: Icons.bloodtype_outlined,
          label: group ?? t(context, 'Blood Group'),
          active: group != null,
          onTap: onGroup,
        ),
        _filterChip(
          context,
          icon: Icons.place_outlined,
          label: gov ?? t(context, 'Governorate'),
          active: gov != null,
          onTap: onGov,
        ),
        _filterChip(
          context,
          icon: Icons.local_fire_department_outlined,
          label: t(context, 'Urgent'),
          active: urgent,
          onTap: onUrgent,
        ),
        _filterChip(
          context,
          icon: Icons.sell_outlined,
          label: tag ?? t(context, 'Tags'),
          active: tag != null,
          onTap: onTag,
        ),
        if (active)
          IconButton(
            onPressed: onClear,
            icon: Icon(Icons.close, size: 18, color: context.bl.hint),
            tooltip: t(context, 'Clear'),
            padding: EdgeInsets.zero,
            constraints:
                const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
      ],
    );
  }

  Widget _filterChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final BlColors c = context.bl;
    return ActionChip(
      avatar: Icon(icon, size: 16, color: active ? c.onPrimary : c.hint),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: active ? c.onPrimary : c.inkMuted,
              fontWeight: FontWeight.w600,
            ),
      ),
      backgroundColor: active ? c.crimson : c.surface,
      side: BorderSide(color: active ? c.crimson : c.fieldBorder),
      onPressed: onTap,
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({
    required this.languageCode,
    this.group,
    this.gov,
    this.urgentOnly = false,
    this.tag,
  });

  final String languageCode;
  final String? group;
  final String? gov;
  final bool urgentOnly;
  final String? tag;

  @override
  Widget build(BuildContext context) {
    // cityKey resolves Arabic/legacy spellings — raw lowercase compare
    // silently hid requests stored under a different spelling.
    final String? govKey =
        gov == null ? null : BloodDataService.cityKey(gov);
    final String? tagKey =
        tag?.replaceAll('#', '').trim().toLowerCase();
    final List<BloodRequestModel> requests = context
        .watch<BloodDataProvider>()
        .visibleRequests
        .where((BloodRequestModel r) =>
            (group == null || r.bloodType == group) &&
            (govKey == null ||
                BloodDataService.cityKey(r.city) == govKey) &&
            (!urgentOnly || r.isUrgent) &&
            (tagKey == null ||
                r.tags.any((String t) =>
                    t.replaceAll('#', '').toLowerCase() == tagKey)))
        .take(3)
        .toList(growable: false);
    if (requests.isEmpty) return const SizedBox.shrink();
    return Column(
      children: <Widget>[
        for (final BloodRequestModel request in requests)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            // Flow: request card -> Post Details (16).
            child: BlRequestCard(
              request: request,
              languageCode: languageCode,
              onTap: () => AppNavigator.push(
                context,
                PostDetailsScreen(request: request),
              ),
            ),
          ),
      ],
    );
  }
}

class _DonorRow extends StatelessWidget {
  const _DonorRow({this.group, this.gov});

  /// Active filter-bar values — the donor card must honour the same
  /// group/governorate scope as the request list above it, otherwise a
  /// filtered search still surfaces donors of other blood groups.
  final String? group;
  final String? gov;

  @override
  Widget build(BuildContext context) {
    final String? govKey =
        gov == null ? null : BloodDataService.cityKey(gov);
    final donors = context.watch<BloodDataProvider>().donors;
    // Same filter as blood_donor.dart: unavailable donors are not shown.
    final donor = donors
        .where((d) =>
            d.available &&
            (group == null || d.bloodGroup == group) &&
            (govKey == null ||
                BloodDataService.cityKey(d.city) == govKey))
        .firstOrNull;
    if (donor == null) return const SizedBox.shrink();
    final UserModel user = context.watch<UserProvider>().user;
    return BlDonorCard(
      name: donor.name,
      bloodGroup: donor.bloodGroup,
      city: donor.city,
      phone: donor.phoneNumber,
      available: donor.available,
      isFavourite:
          donor.ownerId != null && user.favourites.contains(donor.ownerId),
      onFavouriteTap: donor.ownerId == null
          ? null
          : () => UserService.toggleFavouriteWithNotice(
                context.read<UserProvider>(),
                donor.ownerId!,
              ),
      lastDonationAt: donor.lastDonationAt,
      // Flow: donor card -> User Profile (17) of THAT donor.
      onTap: () => AppNavigator.push(
        context,
        ProfileDetailsScreen(subject: BloodDataService.donorSubject(donor)),
      ),
    );
  }
}
