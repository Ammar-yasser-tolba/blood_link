import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/bl_colors.dart';
import '../core/utils/debouncer.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../models/user_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/blood_data_provider.dart';
import '../services/blood_data_service.dart';
import '../services/notification_service.dart';
import '../services/user_service.dart';
import '../widgets/bl/bl_chips.dart';
import '../widgets/bl/bl_directory.dart';
import '../widgets/bl/bl_field.dart';
import '../screens/home/widgets/blood_group_chip.dart';
import '../screens/home/widgets/home_bottom_nav.dart';
import '../screens/home/home_screen.dart';
import '../screens/more_screen.dart';
import '../screens/post_details_screen.dart';
import '../screens/profile_details.dart';
import '../screens/profile_setup/profile_setup_step1_screen.dart';
import '../screens/donor_search_results_screen.dart';
import '../screens/search_results_screen.dart';
import '../screens/tag_detail_screen.dart';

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
  final Debouncer _debouncer = Debouncer();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery ?? '');
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.dispose();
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
              stream: NotificationService.unreadCountStream(),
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
                    onChanged: _onQueryChanged,
                    onSubmitted: (String query) => AppNavigator.push(
                      context,
                      SearchResultsScreen(query: query),
                    ),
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
                  _RequestList(languageCode: languageCode),
                  const SizedBox(height: 24),
                  _SectionLabel(t(context, 'Recent Blood Donor')),
                  const SizedBox(height: 10),
                  _DonorRow(),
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
    final List<String> tags = context.watch<BloodDataProvider>().bestTags;
    if (tags.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final String tag in tags)
          BlTagChip(
            label: tag,
            // Flow: tag chip -> Tag results (39).
            onTap: () => AppNavigator.push(
              context,
              TagDetailScreen(tag: tag),
            ),
          ),
      ],
    );
  }
}

class _RequestList extends StatelessWidget {
  const _RequestList({required this.languageCode});

  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final List<BloodRequestModel> requests = context
        .watch<BloodDataProvider>()
        .visibleRequests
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
  @override
  Widget build(BuildContext context) {
    final donors = context.watch<BloodDataProvider>().donors;
    if (donors.isEmpty) return const SizedBox.shrink();
    final donor = donors.first;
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
