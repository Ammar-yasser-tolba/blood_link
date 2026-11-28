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
import '../services/notification_service.dart';
import '../services/user_service.dart';
import '../widgets/bl/bl_button.dart';
import '../widgets/bl/bl_directory.dart';
import '../widgets/bl/bl_field.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import '../screens/home/widgets/home_bottom_nav.dart';
import '../screens/home/home_screen.dart';
import '../screens/more_screen.dart';
import '../screens/post_details_screen.dart';
import '../screens/profile_details.dart';
import '../screens/profile_setup/profile_setup_step1_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final List<BloodRequestModel> entries = data.searchAll(_query);
    final String trimmed = _query.trim();
    final String displayQuery =
        trimmed.isEmpty ? t(context, 'B+ Blood') : trimmed;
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
                  child: entries.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: <Widget>[
                            BlSearchBar(
                              controller: _controller,
                              hint: t(context, 'Search by name or city'),
                              onChanged: _onQueryChanged,
                              onSubmitted: (String value) {
                                _debouncer.cancel();
                                setState(() => _query = value);
                              },
                              trailing: trimmed.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: Icon(
                                        Icons.close_rounded,
                                        color: c.hint,
                                        size: 20,
                                      ),
                                      onPressed: _clear,
                                    ),
                            ),
                            const SizedBox(height: 40),
                            EmptyStateView(
                              message: '${t(context, 'Nothing found')}\n${t(context, 'No requests or donors match')} "$displayQuery".\n${t(context, 'Try another blood group or a nearby city.')}',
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
                          itemCount: entries.length + 2,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: <Widget>[
                                  BlSearchBar(
                                    controller: _controller,
                                    hint: t(context,
                                        'Search by name or city'),
                                    onChanged: _onQueryChanged,
                                    onSubmitted: (String value) {
                                      _debouncer.cancel();
                                      setState(() => _query = value);
                                    },
                                    trailing: IconButton(
                                      icon: Icon(
                                        Icons.close_rounded,
                                        color: c.hint,
                                        size: 20,
                                      ),
                                      onPressed: _clear,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    '${entries.length} ${t(context, 'results for')} “$displayQuery”',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(color: c.ink),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              );
                            }
                            if (index == 1) return const SizedBox.shrink();
                            final BloodRequestModel entry =
                                entries[index - 2];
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
