import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../screens/country_screen.dart';
import '../screens/delete_account_screen.dart';
import '../screens/donate_us_screen.dart';
import '../screens/forget_password.dart';
import '../screens/logout_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/profile_setup/profile_setup_step1_screen.dart';
import '../screens/profile_setup/profile_setup_step2_screen.dart';
import '../screens/profile_setup/profile_setup_step3_screen.dart';
import '../screens/sign_up.dart';
import '../screens/verification_code.dart';
import 'app_route_names.dart';

/// Named route table.
///
/// All route names live in [AppRouteNames]; the constants below are kept as
/// aliases so existing screens can keep using `AppRoutes.*`.
abstract final class AppRoutes {
  static const String login = AppRouteNames.login;
  static const String signUp = AppRouteNames.signUp;
  static const String forgetPassword = AppRouteNames.forgetPassword;
  static const String verificationCode = AppRouteNames.verificationCode;
  static const String home = AppRouteNames.home;
  static const String profileSetupStep1 = AppRouteNames.profileSetupStep1;
  static const String profileSetupStep2 = AppRouteNames.profileSetupStep2;
  static const String profileSetupStep3 = AppRouteNames.profileSetupStep3;
  static const String donateUs = AppRouteNames.donateUs;
  static const String country = AppRouteNames.country;
  static const String deleteAccount = AppRouteNames.deleteAccount;
  static const String logout = AppRouteNames.logout;

  static Map<String, WidgetBuilder> get routes => <String, WidgetBuilder>{
    login: (BuildContext context) => const LoginScreen(),
    signUp: (BuildContext context) => const SignUpScreen(),
    forgetPassword: (BuildContext context) => const ForgetPasswordScreen(),
    verificationCode: (BuildContext context) {
      final Object? arguments = ModalRoute.of(context)?.settings.arguments;
      final String phoneNumber = arguments is String ? arguments : '';
      return VerificationCodeScreen(phoneNumber: phoneNumber);
    },
    home: (BuildContext context) => _themed(const HomeScreen()),
    profileSetupStep1: (BuildContext context) =>
        _themed(const ProfileSetupStep1Screen()),
    profileSetupStep2: (BuildContext context) =>
        _themed(const ProfileSetupStep2Screen()),
    profileSetupStep3: (BuildContext context) =>
        _themed(const ProfileSetupStep3Screen()),
    donateUs: (BuildContext context) => _themed(
      DonateUsScreen(onBack: () => Navigator.of(context).pop()),
    ),
    country: (BuildContext context) => _themed(
      CountryScreen(
        onBack: () => Navigator.of(context).pop(),
        onNext: () => Navigator.of(context).pop(),
      ),
    ),
    deleteAccount: (BuildContext context) => _themed(
      DeleteAccountScreen(
        onBack: () => Navigator.of(context).pop(),
        onCountryTap: () => Navigator.of(context).pushNamed(AppRoutes.country),
        onLogoutTap: () =>
            Navigator.of(context).pushReplacementNamed(AppRoutes.logout),
        onNo: () => Navigator.of(context).pop(),
      ),
    ),
    logout: (BuildContext context) => _themed(
      LogoutScreen(
        onBack: () => Navigator.of(context).pop(),
        onCountryTap: () => Navigator.of(context).pushNamed(AppRoutes.country),
        onDeleteAccountTap: () =>
            Navigator.of(context).pushReplacementNamed(AppRoutes.deleteAccount),
        onCancel: () => Navigator.of(context).pop(),
      ),
    ),
  };

  /// Applies the home/profile theme only to the new screens so the original
  /// auth screens keep their existing visual design.
  static Widget _themed(Widget child) {
    return Theme(data: buildAppTheme(), child: child);
  }
}
