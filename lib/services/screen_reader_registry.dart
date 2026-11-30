import '../screens/blood_donor.dart';
import '../screens/blood_request_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/inbox_screen.dart';
import '../screens/more_screen.dart';
import '../screens/notification_screen.dart';
import '../screens/post_details_screen.dart';
import '../screens/profile_details.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';

/// Maps each known screen type to a short ENGLISH summary key. The key is
/// passed through `t()` at speak time so the spoken summary follows the
/// app locale (EN + AR). Unknown screens get [genericSummaryKey].
class ScreenReaderRegistry {
  ScreenReaderRegistry._();

  /// Fallback spoken when the current screen has no registered summary.
  static const String genericSummaryKey =
      'This screen shows app content.';

  static const Map<Type, String> _summaries = <Type, String>{
    HomeScreen: 'Home screen: blood requests, donors and quick actions.',
    BloodRequestScreen:
        'Blood requests list: browse open requests by group and city.',
    SearchScreen: 'Search screen: find blood requests and donors.',
    MoreScreen: 'More screen: settings, tools and account options.',
    InboxScreen: 'Inbox: your conversations and messages.',
    NotificationScreen:
        'Notifications: alerts about requests, chat and campaigns.',
    SettingsScreen:
        'Settings: account, notifications, language and accessibility.',
    PostDetailsScreen:
        'Post details: one blood request with pledges and actions.',
    ProfileDetailsScreen:
        'Profile details: a donor profile with badges and contact options.',
    BloodDonorScreen: 'Donors list: browse available blood donors.',
  };

  /// The localized-summary KEY for [screenType], or the generic key.
  static String summaryKeyFor(Type? screenType) =>
      _summaries[screenType] ?? genericSummaryKey;
}
