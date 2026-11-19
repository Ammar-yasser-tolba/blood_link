import 'package:flutter/material.dart';

import '../all_screens_flow.dart';
import '../screens/blog_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/faq_screen.dart';
import '../screens/forget_password.dart';
import '../screens/inbox_screen.dart';
import '../screens/login_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/sign_up.dart';
import '../screens/splash_screen.dart';
import '../screens/tag_detail_screen.dart';
import '../screens/tags_screen.dart';
import '../screens/verification_code.dart';
import '../screens/welcome_screen.dart';
import '../screens/work_as_volunteer_screen.dart';
import 'app_routes.dart';

/// Single place that builds every route.
class AppRouter {
  AppRouter._();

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
      case AppRoutes.forgotPassword:
        return _page(settings, const ForgetPasswordScreen());
      case AppRoutes.verificationCode:
        final phoneNumber = settings.arguments is String
            ? settings.arguments as String
            : '';
        return _page(
          settings,
          VerificationCodeScreen(phoneNumber: phoneNumber),
        );
      case AppRoutes.inbox:
        return _page(settings, const InboxScreen());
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
        // Unknown route: safest fallback is the splash screen.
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

  /// Opens Work as volunteer on top of the current screen so Back returns to
  /// the caller. No existing screen links to it yet.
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

  /// Opens the ordered Chat → Tags → Tag → FAQ → Blog → Settings preview.
  static void toAllScreensFlow(BuildContext context) {
    Navigator.of(context).pushNamed(AppRoutes.allScreensFlow);
  }

  /// Opens the authenticated home and clears Splash/Onboarding/Auth behind it.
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

