import 'package:flutter/material.dart';

import '../all_screens_flow.dart';
import '../screens/blood_donor.dart';
import '../screens/blog_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/create_request.dart';
import '../screens/faq_screen.dart';
import '../screens/forget_password.dart';
import '../screens/inbox_screen.dart';
import '../screens/login_screen.dart';
import '../screens/notification_screen.dart';
import '../screens/profile_basic_info.dart';
import '../screens/profile_details.dart';
import '../screens/profile_photo.dart';
import '../screens/profile_setup.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/sign_up.dart';
import '../screens/splash_screen.dart';
import '../screens/tag_detail_screen.dart';
import '../screens/tags_screen.dart';
import '../screens/verification_code.dart';
import '../screens/welcome_screen.dart';
import '../screens/work_as_volunteer_screen.dart';
import 'app_routes.dart';

/// Central named-route table and route builder.
class AppRouter {
  AppRouter._();

  /// Direct `Navigator.pushNamed` table used by the profile/donor/request flow.
  static final Map<String, WidgetBuilder> routes = {
    AppRoutes.login: (_) => const LoginScreen(),
    AppRoutes.signUp: (_) => const SignUpScreen(),
    AppRoutes.forgetPassword: (_) => const ForgetPasswordScreen(),
    AppRoutes.verificationCode: (_) => const VerificationCodeScreen(),
    AppRoutes.profileSetup: (_) => const ProfileSetupScreen(),
    AppRoutes.profileBasicInfo: (_) => const ProfileBasicInfoScreen(),
    AppRoutes.profilePhoto: (_) => const ProfilePhotoScreen(),
    AppRoutes.profileDetails: (_) => const ProfileDetailsScreen(),
    AppRoutes.bloodDonors: (_) => const BloodDonorScreen(),
    AppRoutes.notification: (_) => const NotificationScreen(),
    AppRoutes.inbox: (_) => const InboxScreen(),
    AppRoutes.createRequest: (_) => const CreateRequestScreen(),
    AppRoutes.search: (_) => const SearchScreen(),
  };

  /// Fallback builder for routes outside [routes] (onboarding/content flow).
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _page(settings, const SplashScreen());
      case AppRoutes.welcome:
        return _page(settings, const Welcome());
      case AppRoutes.login:
        return _page(settings, const LoginScreen());
      case AppRoutes.signUp:
        return _page(settings, const SignUpScreen());
      case AppRoutes.forgetPassword:
        return _page(settings, const ForgetPasswordScreen());
      case AppRoutes.verificationCode:
        return _page(settings, const VerificationCodeScreen());
      case AppRoutes.profileSetup:
        return _page(settings, const ProfileSetupScreen());
      case AppRoutes.profileBasicInfo:
        return _page(settings, const ProfileBasicInfoScreen());
      case AppRoutes.profilePhoto:
        return _page(settings, const ProfilePhotoScreen());
      case AppRoutes.profileDetails:
        return _page(settings, const ProfileDetailsScreen());
      case AppRoutes.bloodDonors:
        return _page(settings, const BloodDonorScreen());
      case AppRoutes.notification:
        return _page(settings, const NotificationScreen());
      case AppRoutes.inbox:
        return _page(settings, const InboxScreen());
      case AppRoutes.createRequest:
        return _page(settings, const CreateRequestScreen());
      case AppRoutes.search:
        return _page(settings, const SearchScreen());
      case AppRoutes.workAsVolunteer:
        return _page(settings, const WorkAsVolunteerScreen());
      case AppRoutes.chat:
        return _page(settings, const ChatScreen());
      case AppRoutes.tags:
        return _page(settings, const TagsScreen());
      case AppRoutes.tagDetail:
        return _page(settings, const TagDetailScreen());
      case AppRoutes.faq:
        return _page(settings, const FaqScreen());
      case AppRoutes.blog:
        return _page(settings, const BlogScreen());
      case AppRoutes.settings:
        return _page(settings, const SettingsScreen());
      case AppRoutes.allScreensFlow:
        return _page(settings, const AllScreensFlow());
      default:
        return _page(
          const RouteSettings(name: AppRoutes.splash),
          const SplashScreen(),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation actions (single place for every route transition)
  // ---------------------------------------------------------------------------

  static void toWelcome(BuildContext context) {
    Navigator.of(context).pushReplacementNamed(AppRoutes.welcome);
  }

  static void toLogin(BuildContext context) {
    Navigator.of(context).pushReplacementNamed(AppRoutes.login);
  }

  static void toSignUp(BuildContext context) {
    Navigator.of(context).pushReplacementNamed(AppRoutes.signUp);
  }

  static void toForgotPassword(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.forgotPassword);
  }

  static void toVerificationCode(BuildContext context, String phoneNumber) {
    Navigator.of(context).pushNamed(
      AppRoutes.verificationCode,
      arguments: phoneNumber,
    );
  }

  static void toWorkAsVolunteer(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.workAsVolunteer);
  }

  static void toChat(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.chat);
  }

  static void toTags(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.tags);
  }

  static void toTagDetail(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.tagDetail);
  }

  static void toFaq(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.faq);
  }

  static void toBlog(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.blog);
  }

  static void toSettings(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.settings);
  }

  static void toAllScreensFlow(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.allScreensFlow);
  }

  static void toHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.inbox,
      (route) => false,
    );
  }

  static MaterialPageRoute<dynamic> _page(
    RouteSettings settings,
    Widget screen,
  ) {
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (_) => screen,
    );
  }
}
