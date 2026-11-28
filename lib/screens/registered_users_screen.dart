import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';
import '../models/user_model.dart';
import '../services/blood_data_provider.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/user_avatar.dart';

/// "Registered Users" — live list of every user profile (avatar, name,
/// city) from the `users` collection. Opened from the Home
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
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final List<UserModel> users = data.users;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthTopBar(title: t(context, 'Registered Users')),
            Expanded(
              child: ListStatusView(
                loading: !data.usersLoaded,
                error: data.hasError,
                onRetry: data.retry,
                child: users.isEmpty
                    ? EmptyStateView(
                        message: t(context, 'No users yet.'),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          setState(() => _refreshKey++);
                          data.retry();
                        await Future<void>.delayed(const Duration(milliseconds: 300));
                        },
                        child: PagedListView(
                          resetKey: _refreshKey,
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(
                            AppSizes.pagePadding,
                          ),
                          itemCount: users.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (BuildContext context, int index) {
                            final UserModel user = users[index];
                            return _UserTile(user: user);
                          },
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.fieldBorder),
      ),
      child: Row(
        children: <Widget>[
          UserAvatar(size: 44, avatarUrl: user.avatarUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  user.name,
                  style: AppTextStyles.listTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if ((user.city ?? '').isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.city!,
                    style: AppTextStyles.listSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
