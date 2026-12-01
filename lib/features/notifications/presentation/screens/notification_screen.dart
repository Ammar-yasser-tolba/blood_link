import 'package:flutter/material.dart';

import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../../l10n/app_strings.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';
import '../../data/services/notification_service.dart';
import '../services/in_app_notifier.dart';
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


