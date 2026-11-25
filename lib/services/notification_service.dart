import 'package:flutter/material.dart';

/// One notification row on the Notification screen (20/21).
class AppNotification {
  const AppNotification({
    required this.icon,
    required this.badgeColor,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.time,
    this.linkLabel,
    this.section = 'Today',
  });

  final IconData icon;
  final Color badgeColor;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String time;
  final String? linkLabel;

  /// Section header the row belongs to ('Today' or 'Yesterday').
  final String section;
}

/// Mock notification feed. When Firebase is added only this list changes.
class NotificationService {
  NotificationService._();

  static const List<AppNotification> notifications = <AppNotification>[
    AppNotification(
      icon: Icons.volunteer_activism,
      badgeColor: Color(0xFF4FD08A),
      badgeLabel: 'Blood Camp',
      title: 'Blood Camp',
      subtitle: 'Dhaka Center create donation nere you!',
      time: '12:42 AM',
    ),
    AppNotification(
      icon: Icons.bloodtype,
      badgeColor: Color(0xFFFF4747),
      badgeLabel: 'Blood Request',
      title: 'Blood Request',
      subtitle: 'Mohmd Search O- Blood',
      time: '12:42 AM',
    ),
    AppNotification(
      icon: Icons.facebook,
      badgeColor: Color(0xFF4DB8F5),
      badgeLabel: 'Facebook live',
      title: 'Facebook live',
      subtitle: 'Dhaka blood will live roday @ 9 PM',
      time: '12:42 AM',
      section: 'Yesterday',
    ),
    AppNotification(
      icon: Icons.chat_bubble_outline,
      badgeColor: Color(0xFFFF4747),
      badgeLabel: 'Message request',
      title: 'Message request',
      subtitle: 'Message recive From Dimen. For reply',
      time: '12:42 AM',
      linkLabel: 'click here',
      section: 'Yesterday',
    ),
  ];

  /// Notifications grouped by section, preserving order.
  static Map<String, List<AppNotification>> get grouped {
    final Map<String, List<AppNotification>> result =
        <String, List<AppNotification>>{};
    for (final AppNotification n in notifications) {
      result.putIfAbsent(n.section, () => <AppNotification>[]).add(n);
    }
    return result;
  }
}
