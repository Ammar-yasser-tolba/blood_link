import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import '../navigation/app_navigator.dart';
import 'country_screen.dart';
import 'login_screen.dart';
import 'logout_screen.dart';
import 'settings/widgets/confirmation_dialog.dart';
import 'settings/widgets/settings_page_content.dart';
import '../l10n/app_strings.dart';

/// Delete Account confirmation shown over the Settings page.
///
/// UI only: all actions are optional callbacks so backend/navigation wiring
/// can be attached later without rebuilding this layout.
class DeleteAccountScreen extends StatelessWidget {
  const DeleteAccountScreen({
    super.key,
    this.onBack,
    this.onLanguageTap,
    this.onCountryTap,
    this.onMoodTap,
    this.onShareAppTap,
    this.onDeleteAccountTap,
    this.onLogoutTap,
    this.onYes,
    this.onNo,
  });

  final VoidCallback? onBack;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onCountryTap;
  final VoidCallback? onMoodTap;
  final VoidCallback? onShareAppTap;
  final VoidCallback? onDeleteAccountTap;
  final VoidCallback? onLogoutTap;
  final VoidCallback? onYes;
  final VoidCallback? onNo;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: SettingsPageContent(
                  // Defaults follow the flow: back/No close the dialog, the
                  // embedded Settings rows keep working, and Logout swaps to
                  // the Logout confirmation.
                  onBack: onBack ?? () => Navigator.of(context).maybePop(),
                  onLanguageTap: onLanguageTap,
                  onCountryTap: onCountryTap ??
                      () => AppNavigator.pushThemed(
                        context,
                        const CountryScreen(),
                      ),
                  onMoodTap: onMoodTap,
                  onShareAppTap: onShareAppTap,
                  onDeleteAccountTap: onDeleteAccountTap,
                  onLogoutTap: onLogoutTap ??
                      () => AppNavigator.pushReplacement(
                        context,
                        const LogoutScreen(),
                      ),
                ),
              ),
              const ModalBarrier(color: AppColors.dialogScrim, dismissible: false),
              Center(
                child: SettingsConfirmationDialog(
                  title: t(context, 'Delete Account'),
                  message: 'Are you Sure, you want to delete account?',
                  leftLabel: t(context, 'Yes'),
                  rightLabel: t(context, 'No'),
                  // Flow: Yes -> Sign In (05); No -> back to Settings.
                  onLeft: onYes ??
                      () async {
                        await UserService.deleteUserDoc();
                        await AuthService.deleteAccount();
                        if (context.mounted) {
                          AppNavigator.resetTo(context, const LoginScreen());
                        }
                      },
                  onRight: onNo ?? () => Navigator.of(context).maybePop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

