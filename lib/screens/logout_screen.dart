import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/auth_session.dart';
import '../core/theme/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import 'country_screen.dart';
import 'delete_account_screen.dart';
import 'login_screen.dart';
import 'settings/widgets/confirmation_dialog.dart';
import 'settings/widgets/settings_page_content.dart';
import '../l10n/app_strings.dart';

/// Logout confirmation shown over the Settings page.
///
/// UI only: all actions are optional callbacks so backend/navigation wiring
/// can be attached later without rebuilding this layout.
class LogoutScreen extends StatelessWidget {
  const LogoutScreen({
    super.key,
    this.onBack,
    this.onLanguageTap,
    this.onCountryTap,
    this.onMoodTap,
    this.onShareAppTap,
    this.onDeleteAccountTap,
    this.onLogoutTap,
    this.onCancel,
    this.onConfirmLogout,
  });

  final VoidCallback? onBack;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onCountryTap;
  final VoidCallback? onMoodTap;
  final VoidCallback? onShareAppTap;
  final VoidCallback? onDeleteAccountTap;
  final VoidCallback? onLogoutTap;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirmLogout;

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
                  onBack: onBack ?? () => Navigator.of(context).maybePop(),
                  onLanguageTap: onLanguageTap,
                  onCountryTap: onCountryTap ??
                      () => AppNavigator.pushThemed(
                        context,
                        const CountryScreen(),
                      ),
                  onMoodTap: onMoodTap,
                  onShareAppTap: onShareAppTap,
                  onDeleteAccountTap: onDeleteAccountTap ??
                      () => AppNavigator.pushReplacement(
                        context,
                        const DeleteAccountScreen(),
                      ),
                  onLogoutTap: onLogoutTap,
                ),
              ),
              const ModalBarrier(color: AppColors.dialogScrim, dismissible: false),
              Center(
                child: SettingsConfirmationDialog(
                  title: t(context, 'Logout'),
                  titleStyle: AppTextStyles.settingsTitle,
                  message: t(
                    context,
                    'Are you Sure, you want to logout?',
                  ),
                  leftLabel: t(context, 'Cancel'),
                  rightLabel: t(context, 'Logout'),
                  // Flow: Logout -> Sign In (05); Cancel -> back.
                  onLeft: onCancel ?? () => Navigator.of(context).maybePop(),
                  onRight: onConfirmLogout ??
                      () async {
                        await AuthSession.signOut();
                        if (context.mounted) {
                          AppNavigator.resetTo(context, const LoginScreen());
                        }
                      },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
