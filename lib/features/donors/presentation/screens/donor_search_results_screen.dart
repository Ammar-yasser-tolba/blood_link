import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../features/requests/data/models/blood_request_model.dart';
import '../../../../features/auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/navigation/home_tabs.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../../../features/requests/data/services/blood_data_provider.dart';
import '../../../../features/notifications/data/services/notification_service.dart';
import '../../../../features/auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';
import '../../../../features/community/presentation/widgets/list_status_view.dart';
import '../../../../features/community/presentation/widgets/paged_list_view.dart';
import '../../../../features/community/presentation/screens/home/widgets/home_bottom_nav.dart';
import '../../../../features/account/presentation/screens/profile_details.dart';
import '../../../../features/account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import '../../../../features/community/presentation/screens/search_screen.dart';
import '../../../../l10n/app_strings.dart';

/// Blood Search donor results — flow screen 25 ("B+ donor results").
///
/// Lists donors matching [bloodGroup] (null = all donors) as donor
/// cards; tapping a card opens that donor's User Profile.
class DonorSearchResultsScreen extends StatefulWidget {
  const DonorSearchResultsScreen({
    super.key,
    this.bloodGroup,
    this.governorate,
  });

  /// The blood group being searched (e.g. 'B+'). Null shows all donors.
  final String? bloodGroup;

  /// Governorate scope (e.g. 'Cairo'); null/empty = all of Egypt. Must
  /// match the scope the Home supply capsules counted with.
  final String? governorate;

  @override
  State<DonorSearchResultsScreen> createState() =>
      _DonorSearchResultsScreenState();
}

class _DonorSearchResultsScreenState
    extends State<DonorSearchResultsScreen> {
  /// Stable stream (perf round).
  late final _unreadCountStream = NotificationService.unreadCountStream();
  int _refreshKey = 0;

  /// Null bloodGroup = all donors — never default to 'B+' (that titled
  /// an all-donors list "B+ Donors").
  String? get _query => widget.bloodGroup;

  List<BloodRequestModel> _donors(BuildContext context) => context
      .watch<BloodDataProvider>()
      .donorResults(
        bloodGroup: widget.bloodGroup,
        governorate: widget.governorate,
      );

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final donors = _donors(context);
    final String heading = _query == null
        ? t(context, 'All donors')
        : '$_query ${t(context, 'Donors')}';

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
                onAvatarTap: () => AppNavigator.push(
                  context,
                  const ProfileSetupStep1Screen(isEdit: true),
                ),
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
                  child: PagedListView(
                    resetKey: _refreshKey,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: donors.isEmpty ? 2 : donors.length + 2,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: <Widget>[
                            BlSearchBar(
                              hint: _query == null
                                  ? t(context, 'Search donors')
                                  : '$_query ${t(context, 'Blood')}',
                              onTap: () => AppNavigator.pushReplacement(
                                context,
                                SearchScreen(initialQuery: _query),
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (_query != null)
                              Text(
                                '${t(context, 'Search Result for')} “$_query ${t(context, 'Blood')}”',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(color: c.ink),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${donors.length} ${t(context, donors.length == 1 ? 'result' : 'results')} · $heading',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: c.hint),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      }
                      if (index == 1) {
                        if (donors.isNotEmpty) return const SizedBox.shrink();
                        return Column(
                          children: <Widget>[
                            const SizedBox(height: 40),
                            EmptyStateView(
                              message: t(context, 'Nothing found'),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              t(context, 'Try another blood group or a nearby city.'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: c.hint),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        );
                      }
                      if (donors.isEmpty) return const SizedBox.shrink();
                      final BloodRequestModel donor =
                          donors[index - 2];
                      return BlDonorCard(
                        name: donor.title,
                        bloodGroup: donor.bloodType,
                        city: donor.city,
                        phone: donor.phone,
                        isFavourite: donor.ownerId != null &&
                            user.favourites.contains(donor.ownerId),
                        onFavouriteTap: donor.ownerId == null
                            ? null
                            : () => UserService
                                .toggleFavouriteWithNotice(
                              context.read<UserProvider>(),
                              donor.ownerId!,
                            ),
                        lastDonationAt: donor.lastDonationAt,
                        ratingAvg: donor.ratingAvg,
                        ratingCount: donor.ratingCount,
                        // Flow: donor card -> that donor's User Profile.
                        onTap: () => AppNavigator.push(
                          context,
                          ProfileDetailsScreen(subject: donor),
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
