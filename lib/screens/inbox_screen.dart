import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../screens/chat_screen.dart';
import '../services/chat_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/inbox_widgets.dart';
import '../l10n/app_strings.dart';

/// Inbox chat list.
///
/// Conversations come from [ChatService]; the search field filters them by
/// name. Tapping a row opens the Chat screen.
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  String _query = '';

  List<ChatConversation> get _visibleChats =>
      ChatService.searchConversations(_query);

  @override
  Widget build(BuildContext context) {
    final List<ChatConversation> chats = _visibleChats;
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
              child: SingleChildScrollView(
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
                        onSubmitted: (String value) =>
                            setState(() => _query = value),
                      ),
                    ),
                    for (int i = 0; i < chats.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppSizes.inboxRowGap),
                      InboxChatRow(
                        name: chats[i].name,
                        message: chats[i].lastMessage,
                        timestamp: chats[i].timestamp,
                        showBlueDot: chats[i].unread,
                        onTap: () => AppNavigator.push(
                          context,
                          const ChatScreen(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
