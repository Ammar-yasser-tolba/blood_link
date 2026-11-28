import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/bl_colors.dart';
import '../l10n/app_strings.dart';
import '../models/user_model.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../services/blood_data_provider.dart';
import '../services/notification_service.dart';
import '../widgets/bl/bl_directory.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import '../screens/home/widgets/home_bottom_nav.dart';
import '../screens/more_screen.dart';
import '../screens/profile_setup/profile_setup_step1_screen.dart';
import '../screens/search_screen.dart';

/// "Registered Users" — live list of every user profile (avatar, name,
/// city) from the `users` collection (flow 54). Opened from the Home
/// "Our Contribution" tile.
class RegisteredUsersScreen extends StatefulWidget {
  const RegisteredUsersScreen({super.key});

  @override
  State<RegisteredUsersScreen> createState() =>
      _RegisteredUsersScreenState();
}

class _RegisteredUsersScreenState extends State<RegisteredUsersScreen> {
  int _refreshKey = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final List<UserModel> users = data.users;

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
                title: t(context, 'Registered users'),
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
                '${users.length} ${t(context, 'members')}',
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
                loading: !data.usersLoaded,
                error: data.hasError,
                onRetry: data.retry,
                child: users.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: <Widget>[
                          const SizedBox(height: 60),
                          EmptyStateView(
                            message: t(context, 'No users yet.'),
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
                          itemCount: users.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (BuildContext context, int index) {
                            return BlUserCard(user: users[index]);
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
            case 1:
              AppNavigator.pushReplacement(context, const SearchScreen());
            case 2:
              AppNavigator.pushReplacement(context, const MoreScreen());
          }
        },
      ),
    );
  }
}
