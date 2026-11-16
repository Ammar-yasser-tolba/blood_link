import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/notification_widgets.dart';

/// Notification list with Today / Yesterday groups.
///
/// UI only: every tappable element keeps an empty callback so the later
/// navigation/backend task can attach the real behaviour without changing the
/// layout.
class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(
              title: 'Notification',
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
                    SizedBox(height: AppSizes.notificationSectionTopGap),
                    NotificationSectionLabel('Today'),
                    SizedBox(height: AppSizes.notificationSectionBottomGap),
                    NotificationRow(
                      icon: Icons.volunteer_activism,
                      badgeColor: AppColors.notificationGreen,
                      badgeLabel: 'Blood Camp',
                      title: 'Blood Camp',
                      subtitle: 'Dhaka Center create donation nere you!',
                      time: '12:42 AM',
                      onTap: () {},
                    ),
                    SizedBox(height: AppSizes.notificationRowGap),
                    NotificationRow(
                      icon: Icons.bloodtype,
                      badgeColor: AppColors.notificationRed,
                      badgeLabel: 'Blood Request',
                      title: 'Blood Request',
                      subtitle: 'Mohmd Search O- Blood',
                      time: '12:42 AM',
                      onTap: () {},
                    ),
                    SizedBox(height: AppSizes.notificationSectionTopGap),
                    NotificationSectionLabel('Yesterday'),
                    SizedBox(height: AppSizes.notificationSectionBottomGap),
                    NotificationRow(
                      icon: Icons.facebook,
                      badgeColor: AppColors.notificationBlue,
                      badgeLabel: 'Facebook live',
                      title: 'Facebook live',
                      subtitle: 'Dhaka blood will live roday @ 9 PM',
                      time: '12:42 AM',
                      onTap: () {},
                    ),
                    SizedBox(height: AppSizes.notificationRowGap),
                    NotificationRow(
                      icon: Icons.chat_bubble_outline,
                      badgeColor: AppColors.notificationRed,
                      badgeLabel: 'Message request',
                      title: 'Message request',
                      subtitle: 'Message recive From Dimen. For reply',
                      time: '12:42 AM',
                      linkLabel: 'click here',
                      onTap: () {},
                      onLinkTap: () {},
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
