import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/utils/debouncer.dart';
import '../../../../l10n/app_strings.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../../auth/data/services/user_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import 'home/widgets/home_bottom_nav.dart';
import 'home/home_screen.dart';
import 'more_screen.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';
import '../../../account/presentation/screens/profile_details.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';

/// General search results — flow screens 27 (results) / 28 (empty).
///
/// [query] is the text the user submitted; results come from
/// [BloodDataService.searchAll] (requests + donors). The search bar is a
/// live field — results update on every keystroke after a short debounce.
class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({super.key, this.query = ''});

  final String query;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  /// Stable stream (perf round).
  late final _unreadCountStream = NotificationService.unreadCountStream();
  late final TextEditingController _controller;
  final Debouncer _debouncer = Debouncer();
  late String _query;
  int _refreshKey = 0;

  @override
  void initState() {
    super.initState();
    _query = widget.query;
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debouncer.run(() {
      if (mounted) setState(() => _query = value);
    });
  }

  void _clear() {
    _debouncer.cancel();
    _controller.clear();
    setState(() => _query = '');
  }

  /// Shared search bar — identical in every list state. The clear icon
  /// shows only when there is a non-empty query.
  Widget _searchBar(BlColors c) {
    return BlSearchBar(
      controller: _controller,
      hint: t(context, 'Search by name or city'),
      onChanged: _onQueryChanged,
      onSubmitted: (String value) {
        _debouncer.cancel();
        setState(() => _query = value);
      },
      trailing: _query.trim().isEmpty
          ? null
          : IconButton(
              icon: Icon(
                Icons.close_rounded,
                color: c.hint,
                size: 20,
              ),
              tooltip: t(context, 'Clear'),
              onPressed: _clear,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final String trimmed = _query.trim();
    // An empty query must not hit the search service — it would return
    // every entry and render a misleading "results for" header.
    final List<BloodRequestModel> entries = trimmed.isEmpty
        ? const <BloodRequestModel>[]
        : data.searchAll(_query);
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
            // The search bar lives OUTSIDE the conditional branches —
            // rendering it inside them swapped the subtree (and killed
            // the TextField's focus/keyboard) on every keystroke that
            // flipped empty/results state.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _searchBar(c),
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
                  child: trimmed.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: <Widget>[
                            const SizedBox(height: 40),
                            EmptyStateView(
                              message: t(context,
                                  'Type what you\'re looking for'),
                            ),
                          ],
                        )
                      : entries.isEmpty
                          ? ListView(
                              physics:
                                  const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              children: <Widget>[
                                const SizedBox(height: 40),
                                EmptyStateView(
                                  message: '${t(context, 'Nothing found')}\n${t(context, 'No requests or donors match')} "$trimmed".\n${t(context, 'Try another blood group or a nearby city.')}',
                                ),
                                const SizedBox(height: 16),
                                Center(
                                  child: BlButton(
                                    label: t(context, 'Clear search'),
                                    variant: BlButtonVariant.secondary,
                                    onPressed: _clear,
                                  ),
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
                          itemCount: entries.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Text(
                                '${entries.length} ${t(context, 'results for')} “$trimmed”',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(color: c.ink),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              );
                            }
                            final BloodRequestModel entry =
                                entries[index - 1];
                            // Flow: request card -> Post Details (16);
                            // donor card -> User Profile (17).
                            if (entry.isDonor) {
                              return BlDonorCard(
                                name: entry.title,
                                bloodGroup: entry.bloodType,
                                city: entry.city,
                                phone: entry.phone,
                                isFavourite: entry.ownerId != null &&
                                    user.favourites
                                        .contains(entry.ownerId),
                                onFavouriteTap: entry.ownerId == null
                                    ? null
                                    : () => UserService
                                        .toggleFavouriteWithNotice(
                                      context.read<UserProvider>(),
                                      entry.ownerId!,
                                    ),
                                lastDonationAt: entry.lastDonationAt,
                                onTap: () => AppNavigator.push(
                                  context,
                                  ProfileDetailsScreen(
                                      subject: entry),
                                ),
                              );
                            }
                            return BlRequestCard(
                              request: entry,
                              languageCode: languageCode,
                              onTap: () => AppNavigator.push(
                                context,
                                PostDetailsScreen(request: entry),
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
        onItemSelected: (int index) {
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
