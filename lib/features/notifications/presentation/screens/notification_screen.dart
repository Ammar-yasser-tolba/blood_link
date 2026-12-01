import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../../l10n/app_strings.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';
import '../../data/services/notification_service.dart';
import '../widgets/notification_widgets.dart';

/// Notification list backed by the Firestore `notifications` collection
/// (flow 20/21).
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
  /// Recreated on retry — a fresh stream resubscribes to Firestore.
  late Stream<List<AppNotification>> _notificationsStream =
      NotificationService.notificationsStream();

  @override
  void initState() {
    super.initState();
    // Opening the screen marks everything read — clears the home badge.
    NotificationService.markAllRead();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Notification')),
            Expanded(
              child: StreamBuilder<List<AppNotification>>(
                stream: _notificationsStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () => setState(() =>
                          _notificationsStream =
                              NotificationService.notificationsStream()),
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
                  if (items.isEmpty) {
                    return RefreshIndicator(
                      onRefresh: () async {
                        // Same resubscribe as the populated path — a bare
                        // setState keeps the stale live subscription.
                        setState(() => _notificationsStream =
                            NotificationService.notificationsStream());
                        await Future<void>.delayed(
                          const Duration(milliseconds: 300),
                        );
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: <Widget>[
                          const SizedBox(height: 100),
                          EmptyStateView(
                            message: t(context, 'No notifications yet'),
                          ),
                        ],
                      ),
                    );
                  }
                  final Map<String, List<AppNotification>> groups =
                      NotificationService.groupByDay(items);
                  return RefreshIndicator(
                    onRefresh: () async {
                      // Recreate the stream like the error-retry path —
                      // a bare setState leaves the same live subscription.
                      setState(() => _notificationsStream =
                          NotificationService.notificationsStream());
                      await Future<void>.delayed(
                        const Duration(milliseconds: 300),
                      );
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      children: <Widget>[
                        for (final String section in groups.keys) ...<Widget>[
                          Padding(
                            padding: const EdgeInsets.only(top: 16, bottom: 4),
                            child: NotificationSectionLabel(section),
                          ),
                          for (int i = 0;
                              i < groups[section]!.length;
                              i++)
                            NotificationRow(
                              icon: groups[section]![i].icon,
                              badgeColor: groups[section]![i].badgeColor,
                              badgeLabel:
                                  groups[section]![i].badgeLabel,
                              // Message rows lead with the sender's name
                              // (the badge already says "Message") so the
                              // list reads like a chat inbox: name + preview.
                              title: groups[section]![i].type == 'message' &&
                                      (groups[section]![i]
                                              .senderName
                                              ?.isNotEmpty ??
                                          false)
                                  ? groups[section]![i].senderName!
                                  : groups[section]![i].title,
                              subtitle: groups[section]![i].subtitle,
                              time: groups[section]![i].time,
                              linkLabel: groups[section]![i].linkLabel,
                              onTap: () => openNotificationTarget(
                                context,
                                groups[section]![i],
                              ),
                              onLinkTap: groups[section]![i]
                                          .linkLabel !=
                                      null
                                  ? () => openNotificationTarget(
                                        context,
                                        groups[section]![i],
                                      )
                                  : null,
                            ),
                        ],
                      ],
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
Future<void> openNotificationTarget(
  BuildContext context,
  AppNotification n, {
  NavigatorState? navigator,
}) async {
  // Tapping a notification marks it read (the badge only counts unread).
  NotificationService.markRead(n.id);
  // When called from the app-level banner listener there is no screen
  // context under the Navigator — navigate through the root
  // NavigatorState instead (fix round 2, T3).
  void pushScreen(Widget screen) {
    if (navigator != null) {
      navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
    } else {
      AppNavigator.push(context, screen);
    }
  }

  if (n.type == 'message') {
    // Flow: message/conversation -> Chat (36).
    pushScreen(
      ChatScreen(
        conversationId: n.conversationId,
        otherUserId: n.senderId,
        otherName: n.senderName ?? t(context, 'User'),
      ),
    );
    return;
  }
  if (n.type == 'request' || n.requestId != null) {
    // Flow: Blood Request item -> Post Details (16). requestById only
    // covers the newest-300 window — fall back to a direct doc fetch so
    // notifications for older requests still open.
    BloodRequestModel? request =
        context.read<BloodDataProvider>().requestById(n.requestId);
    request ??= await context
        .read<BloodDataProvider>()
        .fetchRequestById(n.requestId ?? '');
    if (!context.mounted) return;
    if (request == null) {
      // The request was deleted — never open a broken screen.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t(context, 'This request is no longer available')),
        ),
      );
      return;
    }
    pushScreen(PostDetailsScreen(request: request));
  }
}
