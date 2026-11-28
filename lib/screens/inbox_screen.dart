import 'package:flutter/material.dart';

import '../core/utils/debouncer.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../screens/chat_screen.dart';
import '../services/chat_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/inbox_widgets.dart';
import '../widgets/list_status_view.dart';
import '../widgets/user_avatar.dart';
import 'settings/widgets/confirmation_dialog.dart';
import '../l10n/app_strings.dart';

/// Inbox chat list backed by Firestore `conversations`.
///
/// Rows are my conversations ordered by latest activity; the search field
/// filters them by the other participant's name. Tapping a row opens THAT
/// conversation.
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  String _query = '';
  final Debouncer _debouncer = Debouncer();

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debouncer.run(() {
      if (mounted) setState(() => _query = value);
    });
  }

  /// Confirm-then-delete a conversation (doc + messages, best effort).
  /// The live stream removes the row; the other participant just sees the
  /// conversation gone on their next refresh.
  Future<void> _deleteConversation(ChatConversation chat) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) =>
          SettingsConfirmationDialog(
        title: t(dialogContext, 'Delete conversation'),
        message: t(dialogContext,
            'Delete this conversation? This cannot be undone.'),
        leftLabel: t(dialogContext, 'Cancel'),
        rightLabel: t(dialogContext, 'Delete'),
        onLeft: () => Navigator.of(dialogContext).pop(false),
        onRight: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (ok != true || !mounted) return;
    final bool done = await ChatService.deleteConversation(chat.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          done
              ? t(context, 'Conversation deleted.')
              : t(context, 'Something went wrong. Try again.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String q = _query.trim().toLowerCase();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: t(context, 'Inbox'),
              titleStyle: AppTextStyles.notificationTopBarTitle,
              height: AppSizes.profileDetailsTopBarHeight,
              dividerHeight: 1,
              dividerColor: AppColors.inboxDivider,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  // Streams are recreated on rebuild -> live reload.
                  setState(() {});
                  await Future<void>.delayed(
                    const Duration(milliseconds: 300),
                  );
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(
                  bottom: AppSizes.inboxBottomPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.pagePadding,
                        AppSizes.inboxSearchTopGap,
                        AppSizes.pagePadding,
                        AppSizes.inboxSearchBottomGap,
                      ),
                      child: InboxSearchField(
                        hintText: t(context, 'Search name'),
                        onChanged: _onQueryChanged,
                        onSubmitted: (String value) =>
                            setState(() => _query = value),
                      ),
                    ),
                    StreamBuilder<List<ChatConversation>>(
                      stream: ChatService.conversationsStream(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return ListStatusView(
                            error: true,
                            onRetry: () => setState(() {}),
                            child: const SizedBox.shrink(),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const ListStatusView(
                            loading: true,
                            child: SizedBox.shrink(),
                          );
                        }
                        final List<ChatConversation> all =
                            snapshot.data ?? const <ChatConversation>[];
                        final List<ChatConversation> chats = q.isEmpty
                            ? all
                            : all
                                .where((ChatConversation c) => c.name
                                    .toLowerCase()
                                    .contains(q))
                                .toList(growable: false);
                        if (chats.isEmpty && snapshot.hasData) {
                          return Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                              child: Text(t(context, 'No conversations yet')),
                            ),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < chats.length; i++) ...[
                              if (i > 0)
                                const SizedBox(height: AppSizes.inboxRowGap),
                              InboxChatRow(
                                name: chats[i].name,
                                message: chats[i].lastMessageIsImage
                                    ? t(context, 'Photo')
                                    : chats[i].lastMessage,
                                timestamp: chats[i].timestamp,
                                showBlueDot: chats[i].unread,
                                avatar: RemoteUserAvatar(
                                  userId: chats[i].otherUserId,
                                  size: AppSizes.inboxAvatarSize,
                                ),
                                onTap: () => AppNavigator.push(
                                  context,
                                  ChatScreen(
                                    conversationId: chats[i].id,
                                    otherUserId: chats[i].otherUserId,
                                    otherName: chats[i].name,
                                  ),
                                ),
                                onDelete: () =>
                                    _deleteConversation(chats[i]),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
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
