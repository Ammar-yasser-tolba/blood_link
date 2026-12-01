/// Maps each known screen's route name (its `runtimeType.toString()`,
/// set as `RouteSettings.name` by `AppNavigator`) to a short ENGLISH
/// summary key. The key is passed through `t()` at speak time so the
/// spoken summary follows the app locale (EN + AR). Unknown screens get
/// [genericSummaryKey].
class ScreenReaderRegistry {
  ScreenReaderRegistry._();

  /// Fallback spoken when the current screen has no registered summary.
  static const String genericSummaryKey =
      'This screen shows app content.';

  static const Map<String, String> _summaries = <String, String>{
    'HomeScreen':
        'Home screen: blood requests, donors and quick actions.',
    'BloodRequestScreen':
        'Blood requests list: browse open requests by group and city.',
    'SearchScreen': 'Search screen: find blood requests and donors.',
    'MoreScreen': 'More screen: settings, tools and account options.',
    'InboxScreen': 'Inbox: your conversations and messages.',
    'NotificationScreen':
        'Notifications: alerts about requests, chat and campaigns.',
    'SettingsScreen':
        'Settings: account, notifications, language and accessibility.',
    'PostDetailsScreen':
        'Post details: one blood request with pledges and actions.',
    'ProfileDetailsScreen':
        'Profile details: a donor profile with badges and contact options.',
    'BloodDonorScreen': 'Donors list: browse available blood donors.',
  };

  /// The localized-summary KEY for [screenName], or the generic key.
  static String summaryKeyFor(String? screenName) =>
      _summaries[screenName] ?? genericSummaryKey;
}
