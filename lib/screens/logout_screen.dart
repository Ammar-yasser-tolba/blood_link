import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import 'settings/widgets/confirmation_dialog.dart';
import 'settings/widgets/settings_page_content.dart';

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
                  onBack: onBack,
                  onLanguageTap: onLanguageTap,
                  onCountryTap: onCountryTap,
                  onMoodTap: onMoodTap,
                  onShareAppTap: onShareAppTap,
                  onDeleteAccountTap: onDeleteAccountTap,
                  onLogoutTap: onLogoutTap,
                ),
              ),
              const ModalBarrier(color: AppColors.dialogScrim, dismissible: false),
              Center(
                child: SettingsConfirmationDialog(
                  title: 'Logout',
                  titleStyle: AppTextStyles.settingsTitle,
                  message: 'Are you Sure, you want to logout?',
                  leftLabel: 'Cancel',
                  rightLabel: 'Logout',
                  onLeft: onCancel,
                  onRight: onConfirmLogout,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
