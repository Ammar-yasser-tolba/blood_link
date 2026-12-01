import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../features/chat/data/services/chat_service.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';
import '../../../../features/community/presentation/widgets/list_status_view.dart';
import '../../../../features/account/presentation/widgets/user_avatar.dart';

/// Settings → Blocked users (evolution T7): live list of everyone the
/// current user has blocked, each with an Unblock action.
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  /// Stable stream (perf round).
  late Stream<List<BlockedUser>> _blockedUsersStream =
      ChatService.blockedUsersStream();

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Blocked users')),
            Expanded(
              child: StreamBuilder<List<BlockedUser>>(
                stream: _blockedUsersStream,
                builder: (BuildContext context,
                    AsyncSnapshot<List<BlockedUser>> snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () => setState(() =>
                          _blockedUsersStream =
                              ChatService.blockedUsersStream()),
                      child: const SizedBox(height: 120),
                    );
                  }
                  if (!snap.hasData) {
                    return const ListStatusView(
                      loading: true,
                      child: SizedBox(height: 120),
                    );
                  }
                  final List<BlockedUser> users = snap.data!;
                  if (users.isEmpty) {
                    return EmptyStateView(
                      message: t(context, 'No blocked users'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: users.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: c.divider),
                    itemBuilder: (BuildContext context, int i) {
                      final BlockedUser u = users[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: RemoteUserAvatar(userId: u.id, size: 40),
                        title: Text(
                          u.name.isEmpty
                              ? t(context, 'User')
                              : u.name,
                          style: tt.bodyLarge?.copyWith(color: c.ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: TextButton(
                          onPressed: () =>
                              ChatService.unblockUser(u.id),
                          child: Text(
                            t(context, 'Unblock'),
                            style: tt.labelMedium?.copyWith(
                              color: c.crimson,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
