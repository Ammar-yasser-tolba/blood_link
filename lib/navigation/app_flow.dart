import 'package:blood_link/screens/blog_screen.dart';
import 'package:blood_link/screens/chat_screen.dart';
import 'package:blood_link/screens/faq_screen.dart';
import 'package:blood_link/screens/forget_password.dart';
import 'package:blood_link/screens/inbox_screen.dart';
import 'package:blood_link/screens/login_screen.dart';
import 'package:blood_link/screens/settings_screen.dart';
import 'package:blood_link/screens/sign_up.dart';
import 'package:blood_link/screens/tag_detail_screen.dart';
import 'package:blood_link/screens/tags_screen.dart';
import 'package:blood_link/screens/verification_code.dart';
import 'package:flutter/material.dart';

typedef ScreenBuilder = Widget Function();

/// The single place where the numbered screen order is defined.
/// Change this list to reorder the flow; screen buttons only use the indices.
class AppFlow {
  AppFlow._();

  static final List<ScreenBuilder> orderedScreens = <ScreenBuilder>[
    () => const InboxScreen(),        // 34_Inbox
    () => const ChatScreen(),         // 36_Chat
    () => const TagsScreen(),         // 38_Tags
    () => const TagDetailScreen(),    // 39_Tag
    () => const FaqScreen(),          // 40_FAQ
    () => const BlogScreen(),         // 41_Blog
    () => const SettingsScreen(),     // 42_Settings
  ];

  static const int inboxIndex = 0;
  static const int chatIndex = 1;
  static const int tagsIndex = 2;
  static const int tagDetailIndex = 3;
  static const int faqIndex = 4;
  static const int blogIndex = 5;
  static const int settingsIndex = 6;

  static Widget get firstScreen => orderedScreens.first();

  static Widget inbox() => orderedScreens[inboxIndex]();

  // Side branches.
  static Widget login() => const LoginScreen();
  static Widget signUp() => const SignUpScreen();
  static Widget forgotPassword() => const ForgetPasswordScreen();
  static Widget verificationCode(String phoneNumber) {
    // The number is kept in the shared user state; the screen reads it there.
    return const VerificationCodeScreen();
  }

  /// Advance one step in the numbered flow with a normal push, so Back works.
  static void goNext(BuildContext context, {required int currentIndex}) {
    final nextIndex = currentIndex + 1;
    if (nextIndex >= orderedScreens.length) return;
    pushScreen(context, orderedScreens[nextIndex]());
  }

  static void pushScreen(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<dynamic>(builder: (_) => screen),
    );
  }

  /// One-way steps (Splash, onboarding) cannot be returned to.
  static void replaceWith(BuildContext context, Widget screen) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<dynamic>(builder: (_) => screen),
    );
  }

  /// Clears the stack after Login / Sign Up.
  static void resetTo(BuildContext context, Widget screen) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<dynamic>(builder: (_) => screen),
      (_) => false,
    );
  }
}
