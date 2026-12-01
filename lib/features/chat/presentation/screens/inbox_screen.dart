import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/utils/debouncer.dart';

import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import 'chat_screen.dart';
import '../../../../features/chat/data/services/chat_service.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';
import '../widgets/inbox_widgets.dart';
import '../../../../features/community/presentation/widgets/list_status_view.dart';
import '../../../../features/account/presentation/widgets/user_avatar.dart';
import '../../../../features/account/presentation/screens/settings/widgets/confirmation_dialog.dart';

/// Inbox chat list backed by Firestore `conversations` (flow 22).
///
/// Rows are my conversations ordered by latest activity; the search field
/// filters them by the other participant's name. Tapping a row opens THAT
/// conversation; the trailing delete action removes it after confirmation.
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  /// Recreated on retry/refresh — a fresh stream resubscribes.
  late Stream<List<ChatConversation>> _conversationsStream =
      ChatService.conversationsStream();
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
    final BlColors c = context.bl;
    final String q = _query.trim().toLowerCase();
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Inbox')),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: InboxSearchField(
                hintText: t(context, 'Search name'),
                onChanged: _onQueryChanged,
                onSubmitted: (String value) {
                  if (!mounted) return;
                  setState(() => _query = value);
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  // Recreate the stream -> live reload.
                  setState(() => _conversationsStream =
                      ChatService.conversationsStream());
                  await Future<void>.delayed(
                    const Duration(milliseconds: 300),
                  );
                },
                child: StreamBuilder<List<ChatConversation>>(
                  stream: _conversationsStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return ListStatusView(
                        error: true,
                        onRetry: () => setState(() =>
                            _conversationsStream =
                                ChatService.conversationsStream()),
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
                            .where((ChatConversation chat) => chat.name
                                .toLowerCase()
                                .contains(q))
                            .toList(growable: false);
                    if (chats.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: <Widget>[
                          const SizedBox(height: 80),
                          EmptyStateView(
                            message: t(context, 'No conversations yet'),
                          ),
                        ],
                      );
                    }
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 24),
                      itemCount: chats.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: c.divider),
                      itemBuilder: (context, i) {
                        final ChatConversation chat = chats[i];
                        final String displayName = chat.otherUserDeleted
                            ? t(context, 'Deleted user')
                            : chat.name;
                        return InboxChatRow(
                          name: displayName,
                          message: chat.lastMessageIsImage
                              ? t(context, 'Photo')
                              : chat.lastMessageIsVoice
                                  ? t(context, 'Voice message')
                                  : chat.lastMessage,
                          timestamp: chat.timestamp,
                          showBlueDot: chat.unread,
                          avatar: RemoteUserAvatar(
                            userId: chat.otherUserId,
                            size: 48,
                          ),
                          onTap: () => AppNavigator.push(
                            context,
                            ChatScreen(
                              conversationId: chat.id,
                              otherUserId: chat.otherUserId,
                              otherName: displayName,
                            ),
                          ),
                          onDelete: () => _deleteConversation(chat),
                          blocked: chat.blockedByMe,
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
