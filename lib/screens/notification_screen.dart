import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../screens/chat_screen.dart';
import '../screens/inbox_screen.dart';
import '../screens/post_details_screen.dart';
import '../services/blood_data_service.dart';
import '../services/notification_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/notification_widgets.dart';
import '../l10n/app_strings.dart';

/// Notification list with Today / Yesterday groups.
///
/// Rows come from [NotificationService]; tapping a blood-related item opens
/// Post Details, a message item opens Chat/Inbox.
class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  void _openNotification(BuildContext context, AppNotification n) {
    switch (n.badgeLabel) {
      case 'Blood Camp':
      case 'Blood Request':
        // Flow: Blood Request / Camp item -> Post Details (16).
        AppNavigator.push(
          context,
          PostDetailsScreen(request: BloodDataService.fallbackRequest),
        );
      case 'Message request':
        // Flow: message/conversation -> Chat (36).
        AppNavigator.push(context, const ChatScreen());
      default:
        break; // Facebook live etc. stay placeholders until backend exists.
    }
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, List<AppNotification>> groups =
        NotificationService.grouped;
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
              child: SingleChildScrollView(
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
                          onTap: () => _openNotification(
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
            ),
          ],
        ),
      ),
    );
  }
}
