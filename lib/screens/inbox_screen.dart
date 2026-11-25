import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../screens/chat_screen.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/inbox_widgets.dart';

/// Inbox chat list.
///
/// UI only: every tappable element keeps an empty callback so the later
/// navigation/backend task can attach the real behaviour without changing the
/// layout. Sample chats mirror the design; no shared user state.
class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  static const List<_InboxChat> _sampleChats = [
    _InboxChat(
      name: 'Chat with admin',
      message: 'saepe eveniet ut et voluptates',
      timestamp: 'Yesterday',
    ),
    _InboxChat(
      name: 'Jenny Wilson',
      message: 'saepe eveniet ut et voluptates',
      timestamp: '12:42 AM',
      showBlueDot: true,
    ),
    _InboxChat(
      name: 'Robert Fox',
      message: 'saepe eveniet ut et voluptates',
      timestamp: '12:42 AM',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(
              title: 'Inbox',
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
                      child: const InboxSearchField(),
                    ),
                    for (int i = 0; i < _sampleChats.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: AppSizes.inboxRowGap),
                      InboxChatRow(
                        name: _sampleChats[i].name,
                        message: _sampleChats[i].message,
                        timestamp: _sampleChats[i].timestamp,
                        showBlueDot: _sampleChats[i].showBlueDot,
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

class _InboxChat {
  final String name;
  final String message;
  final String timestamp;
  final bool showBlueDot;

  const _InboxChat({
    required this.name,
    required this.message,
    required this.timestamp,
    this.showBlueDot = false,
  });
}
