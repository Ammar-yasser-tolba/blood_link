import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_flow.dart';
import '../models/conversation_model.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/conversation_tile.dart';
import '../widgets/search_field.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const List<ConversationModel> _conversations = [
    ConversationModel(
      name: 'Chat with admin',
      message: 'saepe eveniet ut et voluptates',
      time: 'Yeasterday',
      isAdmin: true,
    ),
    ConversationModel(
      name: 'Jenny Wilson',
      message: 'saepe eveniet ut et voluptates',
      time: '12:42 AM',
      unreadCount: 1,
    ),
    ConversationModel(
      name: 'Robert Fox',
      message: 'saepe eveniet ut et voluptates',
      time: '12:42 AM',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(title: 'Inbox', titleStyle: AppTextStyles.pageTitle),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(bottom: AppDimens.xxl),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppDimens.screenPadding,
                        18,
                        AppDimens.screenPadding,
                        0,
                      ),
                      child: SearchField(
                        controller: _searchController,
                        hint: 'Search name',
                      ),
                    ),
                    const SizedBox(height: AppDimens.md),
                    for (final conversation in _conversations)
                      ConversationTile(
                        conversation: conversation,
                        onTap: () => AppFlow.goNext(
                          context,
                          currentIndex: AppFlow.inboxIndex,
                        ),
                      ),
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
