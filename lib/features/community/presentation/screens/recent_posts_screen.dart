import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import 'home/home_screen.dart';
import 'home/widgets/home_bottom_nav.dart';
import 'more_screen.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import 'search_screen.dart';

/// "View more" behind the Home Recent Post section: every visible request,
/// newest first, as request cards with pull-to-refresh (flow 52).
class RecentPostsScreen extends StatefulWidget {
  const RecentPostsScreen({super.key});

  @override
  State<RecentPostsScreen> createState() => _RecentPostsScreenState();
}

class _RecentPostsScreenState extends State<RecentPostsScreen> {
  /// Stable stream (perf round).
  late final _unreadCountStream = NotificationService.unreadCountStream();
  int _refreshKey = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final List<BloodRequestModel> posts = data.visibleRequests;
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
                title: t(context, 'All posts'),
                user: user,
                badgeCount: snapshot.data ?? 0,
                showBack: false,
                onAvatarTap: () => AppNavigator.push(
                  context,
                  const ProfileSetupStep1Screen(isEdit: true),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                '${posts.length} ${t(context, 'requests, newest first')}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: c.hint),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: ListStatusView(
                loading: data.isLoading,
                error: data.hasError,
                onRetry: data.retry,
                child: posts.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: <Widget>[
                          const SizedBox(height: 60),
                          EmptyStateView(
                            message: t(
                              context,
                              'No blood requests yet. Be the first to create one!',
                            ),
                          ),
                        ],
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          setState(() => _refreshKey++);
                          data.retry();
                          await Future<void>.delayed(
                              const Duration(milliseconds: 300));
                        },
                        child: PagedListView(
                          resetKey: _refreshKey,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                              16, 12, 16, 120),
                          itemCount: posts.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (BuildContext context, int index) {
                            final BloodRequestModel post = posts[index];
                            return BlRequestCard(
                              request: post,
                              languageCode: languageCode,
                              onTap: () => AppNavigator.push(
                                context,
                                PostDetailsScreen(request: post),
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
        selectedIndex: 0,
        onItemSelected: (int index) {
          switch (index) {
            case 0:
              // Home tab: this screen is normally pushed ON TOP of Home —
              // pop back to it instead of stacking a duplicate. Fall back
              // to a fresh HomeScreen when opened as the root route
              // (assistant command).
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                AppNavigator.pushReplacement(
                    context, const HomeScreen());
              }
            case 1:
              AppNavigator.pushReplacement(
                  context, const SearchScreen());
            case 2:
              AppNavigator.pushReplacement(context, const MoreScreen());
          }
        },
      ),
    );
  }
}
