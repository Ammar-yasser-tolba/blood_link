import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../screens/chat_screen.dart';
import '../screens/inbox_screen.dart';
import '../screens/post_details_screen.dart';
import '../services/blood_data_provider.dart';
import '../services/notification_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/list_status_view.dart';
import '../widgets/notification_widgets.dart';
import 'package:provider/provider.dart';
import '../l10n/app_strings.dart';

/// Notification list backed by the Firestore `notifications` collection.
///
/// Live stream grouped Today / Yesterday by real dates; empty state when the
/// user has none. Message rows open that conversation; request rows open the
/// matching Post Details.
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    // Opening the screen marks everything read — clears the home badge.
    NotificationService.markAllRead();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              title: t(context, 'Notification'),
              titleStyle: AppTextStyles.notificationTopBarTitle,
              height: AppSizes.profileDetailsTopBarHeight,
              dividerHeight: AppSizes.notificationDividerHeight,
              dividerColor: AppColors.divider,
            ),
            Expanded(
              child: StreamBuilder<List<AppNotification>>(
                stream: NotificationService.notificationsStream(),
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
                  final List<AppNotification> items =
                      snapshot.data ?? const <AppNotification>[];
                  if (items.isEmpty && snapshot.hasData) {
                    return RefreshIndicator(
                      onRefresh: () async {
                        setState(() {});
                        await Future<void>.delayed(
                          const Duration(milliseconds: 300),
                        );
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: <Widget>[
                          const SizedBox(height: 120),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text(
                                t(context, 'No notifications yet'),
                                style: AppTextStyles.bodyMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  final Map<String, List<AppNotification>> groups =
                      NotificationService.groupByDay(items);
                  return RefreshIndicator(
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
                      left: AppSizes.pagePadding,
                      right: AppSizes.pagePadding,
                      bottom: AppSizes.notificationBottomPadding,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final String section in groups.keys) ...[
                          SizedBox(height: AppSizes.notificationSectionTopGap),
                          NotificationSectionLabel(section),
                          SizedBox(height: AppSizes.notificationSectionBottomGap),
                          for (int i = 0; i < groups[section]!.length; i++) ...[
                            NotificationRow(
                              icon: groups[section]![i].icon,
                              badgeColor: groups[section]![i].badgeColor,
                              badgeLabel: groups[section]![i].badgeLabel,
                              title: groups[section]![i].title,
                              subtitle: groups[section]![i].subtitle,
                              time: groups[section]![i].time,
                              linkLabel: groups[section]![i].linkLabel,
                              onTap: () => openNotificationTarget(
                                context,
                                groups[section]![i],
                              ),
                              onLinkTap: groups[section]![i].linkLabel != null
                                  ? () => AppNavigator.push(
                                        context,
                                        const InboxScreen(),
                                      )
                                  : null,
                            ),
                            if (i < groups[section]!.length - 1)
                              SizedBox(height: AppSizes.notificationRowGap),
                          ],
                        ],
                      ],
                    ),
                    ),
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

/// Shared notification tap routing: marks the notification read, then opens
/// the Chat screen for message-type notifications or Post Details for
/// request-type ones. Used by the list tile and the Home banner.
void openNotificationTarget(BuildContext context, AppNotification n) {
  // Tapping a notification marks it read (the badge only counts unread).
  NotificationService.markRead(n.id);
  if (n.type == 'message') {
    // Flow: message/conversation -> Chat (36).
    AppNavigator.push(
      context,
      ChatScreen(
        conversationId: n.conversationId,
        otherUserId: n.senderId,
        otherName: n.senderName ?? 'User',
      ),
    );
    return;
  }
  if (n.type == 'request' || n.requestId != null) {
    // Flow: Blood Request item -> Post Details (16).
    final request =
        context.read<BloodDataProvider>().requestById(n.requestId);
    if (request == null) {
      // The request was deleted — never open a broken screen.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t(context, 'This request is no longer available')),
        ),
      );
      return;
    }
    AppNavigator.push(context, PostDetailsScreen(request: request));
  }
}
