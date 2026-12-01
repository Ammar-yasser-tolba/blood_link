import 'package:flutter/widgets.dart';

import 'package:blood_link/features/account/presentation/screens/delete_account_screen.dart';
import 'package:blood_link/features/account/presentation/screens/language_screen.dart';
import 'package:blood_link/features/account/presentation/screens/logout_screen.dart';
import 'package:blood_link/features/account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import 'package:blood_link/features/account/presentation/screens/settings_screen.dart';
import 'package:blood_link/features/account/presentation/screens/theme_screen.dart';
import 'package:blood_link/features/assistant/presentation/screens/ai_chat_screen.dart';
import 'package:blood_link/features/chat/presentation/screens/inbox_screen.dart';
import 'package:blood_link/features/community/presentation/screens/announcements_screen.dart';
import 'package:blood_link/features/community/presentation/screens/blog_screen.dart';
import 'package:blood_link/features/community/presentation/screens/campaigns_screen.dart';
import 'package:blood_link/features/community/presentation/screens/faq_screen.dart';
import 'package:blood_link/features/community/presentation/screens/health_tips_screen.dart';
import 'package:blood_link/features/community/presentation/screens/home/home_screen.dart';
import 'package:blood_link/features/community/presentation/screens/more_screen.dart';
import 'package:blood_link/features/community/presentation/screens/recent_posts_screen.dart';
import 'package:blood_link/features/community/presentation/screens/search_screen.dart';
import 'package:blood_link/features/community/presentation/screens/tags_screen.dart';
import 'package:blood_link/features/community/presentation/screens/work_as_volunteer_screen.dart';
import 'package:blood_link/features/donors/presentation/screens/blood_banks_screen.dart';
import 'package:blood_link/features/donors/presentation/screens/blood_donor.dart';
import 'package:blood_link/features/donors/presentation/screens/compatibility_screen.dart';
import 'package:blood_link/features/donors/presentation/screens/create_donor_blood_screen.dart';
import 'package:blood_link/features/donors/presentation/screens/emergency_screen.dart';
import 'package:blood_link/features/notifications/presentation/screens/notification_screen.dart';
import 'package:blood_link/features/requests/presentation/screens/blood_request_screen.dart';
import 'package:blood_link/features/requests/presentation/screens/create_request.dart';
import 'package:blood_link/features/requests/presentation/screens/governorate_demand_screen.dart';
import 'package:blood_link/features/requests/presentation/screens/leaderboard_screen.dart';
import 'package:blood_link/features/requests/presentation/screens/my_donations_screen.dart';
import 'package:blood_link/features/requests/presentation/screens/my_pledges_screen.dart';
import 'package:blood_link/features/requests/presentation/screens/thankyou_wall_screen.dart';
import 'package:blood_link/features/requests/presentation/screens/watchlist_screen.dart';

/// One voice-command destination: every phrase (lowercased EN + AR
/// dialect) that should open [screen].
class AssistantCommand {
  const AssistantCommand(this.phrases, this.screen);

  final List<String> phrases;
  final Widget screen;
}

/// Ordered phrase → destination map for the assistant's voice command.
/// FIRST match wins, so keep multi-word/specific phrases BEFORE the
/// generic ones they contain (e.g. 'my donations' before 'donations',
/// 'new request' before 'requests').
const List<AssistantCommand> assistantCommands =
    <AssistantCommand>[
  // --- Specific / multi-word first ---
  AssistantCommand(
    <String>['new request', 'create request', 'طلب جديد', 'انشاء طلب',
        'إنشاء طلب', 'اعمل طلب'],
    CreateRequestScreen(),
  ),
  AssistantCommand(
    <String>['my donations', 'my donation', 'donations', 'تبرعاتي',
        'تبرعات', 'سجل تبرعاتي'],
    MyDonationsScreen(),
  ),
  AssistantCommand(
    <String>['my pledges', 'pledges', 'وعودي', 'pledge'],
    MyPledgesScreen(),
  ),
  AssistantCommand(
    <String>['blood banks', 'blood bank', 'بنوك الدم', 'بنك الدم', 'banks'],
    BloodBanksScreen(),
  ),
  AssistantCommand(
    <String>['health tips', 'health tip', 'نصائح', 'نصيحة', 'health'],
    HealthTipsScreen(),
  ),
  AssistantCommand(
    <String>['announcements', 'announcement', 'إعلانات', 'اعلانات',
        'أخبار', 'اخبار'],
    AnnouncementsScreen(),
  ),
  AssistantCommand(
    <String>['leaderboard', 'top donors', 'المتصدرين', 'المتصدر', 'الأوائل'],
    LeaderboardScreen(),
  ),
  AssistantCommand(
    <String>['campaigns', 'campaign', 'حملات', 'حملة'],
    CampaignsScreen(),
  ),
  AssistantCommand(
    <String>['volunteer', 'work as volunteer', 'متطوع', 'تطوع'],
    WorkAsVolunteerScreen(),
  ),
  AssistantCommand(
    <String>['faq', 'questions', 'أسئلة', 'اسئلة', 'شائعة', 'شائعه'],
    FaqScreen(),
  ),
  AssistantCommand(
    <String>['language', 'لغة', 'لغتي'],
    LanguageScreen(),
  ),
  AssistantCommand(
    <String>['theme', 'dark mode', 'light mode', 'مظهر', 'وضع ليلي',
        'الثيم'],
    ThemeScreen(),
  ),
  AssistantCommand(
    <String>['delete account', 'delete my account', 'حذف الحساب',
        'مسح الحساب', 'امسح حسابي'],
    DeleteAccountScreen(),
  ),
  AssistantCommand(
    <String>['logout', 'log out', 'sign out', 'خروج', 'تسجيل الخروج'],
    LogoutScreen(),
  ),
  AssistantCommand(
    <String>['watchlist', 'favorites', 'favourites', 'saved searches',
        'المفضلة', 'المفضله', 'قائمة المفضلة'],
    WatchlistScreen(),
  ),
  AssistantCommand(
    <String>['blog', 'articles', 'posts', 'مقالات', 'مقال', 'مدونة'],
    BlogScreen(),
  ),
  AssistantCommand(
    <String>['compatibility', 'compatible', 'توافق', 'التوافق'],
    CompatibilityScreen(),
  ),
  AssistantCommand(
    <String>['thank', 'thank you wall', 'gratitude', 'جدار الشكر', 'شكر'],
    ThankYouWallScreen(),
  ),
  AssistantCommand(
    <String>['governorate demand', 'demand', 'احتياج المحافظات',
        'الاحتياج', 'احتياجات'],
    GovernorateDemandScreen(),
  ),
  AssistantCommand(
    <String>['recent posts', 'latest posts', 'أحدث المشاركات', 'احدث المشاركات',
        'أحدث الطلبات'],
    RecentPostsScreen(),
  ),
  AssistantCommand(
    <String>['tags', 'وسوم', 'الوسوم', 'tag'],
    TagsScreen(),
  ),
  AssistantCommand(
    <String>['assistant', 'ai chat', 'المساعد', 'مساعد', 'المساعد الصحي'],
    AiChatScreen(),
  ),
  AssistantCommand(
    <String>['profile', 'my profile', 'account', 'البروفايل', 'حسابي',
        'بروفايلي', 'حساب'],
    ProfileSetupStep1Screen(isEdit: true),
  ),
  // --- Generic destinations ---
  AssistantCommand(
    <String>['home', 'الرئيسية', 'الرئيسيه', 'هوم'],
    HomeScreen(),
  ),
  AssistantCommand(
    <String>['search', 'find', 'بحث', 'ابحث'],
    SearchScreen(),
  ),
  AssistantCommand(
    <String>['notifications', 'alerts', 'إشعارات', 'تنبيهات'],
    NotificationScreen(),
  ),
  AssistantCommand(
    <String>['inbox', 'messages', 'message', 'chat', 'الرسائل', 'رسالة',
        'محادثة', 'محادثات'],
    InboxScreen(),
  ),
  AssistantCommand(
    <String>['blood requests', 'requests', 'request', 'طلبات الدم',
        'الطلبات', 'طلب'],
    // allGroups: the default 'B+' filter would hide most requests.
    BloodRequestScreen(allGroups: true),
  ),
  AssistantCommand(
    <String>['donors', 'donor', 'المتبرعين', 'متبرع', 'متبرعين'],
    BloodDonorScreen(),
  ),
  AssistantCommand(
    <String>['donate blood', 'donate', 'donation', 'تبرع', 'تبرع بالدم'],
    CreateDonorBloodScreen(),
  ),
  AssistantCommand(
    <String>['more', 'المزيد', 'المزيد من'],
    MoreScreen(),
  ),
  AssistantCommand(
    <String>['settings', 'الإعدادات', 'الاعدادات', 'إعدادات'],
    SettingsScreen(),
  ),
  AssistantCommand(
    <String>['emergency', 'help', 'طوارئ', 'الطوارئ'],
    EmergencyScreen(),
  ),
];
