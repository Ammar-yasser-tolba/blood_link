import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_colors.dart';
import 'settings/widgets/confirmation_dialog.dart';
import 'settings/widgets/settings_page_content.dart';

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
                  title: 'Delete Account',
                  message: 'Are you Sure, you want to delete account?',
                  leftLabel: 'Yes',
                  rightLabel: 'No',
                  onLeft: onYes,
                  onRight: onNo,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

