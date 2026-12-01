import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../auth/data/core/auth_session.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../core/navigation/app_navigator.dart';
import 'select_city_screen.dart';
import 'delete_account_screen.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import 'settings/widgets/confirmation_dialog.dart';
import 'settings/widgets/settings_page_content.dart';
import '../../../../l10n/app_strings.dart';

/// Logout confirmation shown over the Settings page.
///
/// UI only: all actions are optional callbacks so backend/navigation wiring
/// can be attached later without rebuilding this layout.
class LogoutScreen extends StatelessWidget {
  const LogoutScreen({
    super.key,
    this.onBack,
    this.onLanguageTap,
    this.onGovernorateTap,
    this.onShareAppTap,
    this.onDeleteAccountTap,
    this.onLogoutTap,
    this.onCancel,
    this.onConfirmLogout,
  });

  final VoidCallback? onBack;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onGovernorateTap;
  final VoidCallback? onShareAppTap;
  final VoidCallback? onDeleteAccountTap;
  final VoidCallback? onLogoutTap;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirmLogout;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: c.background,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: SettingsPageContent(
                  onBack: onBack ?? () => Navigator.of(context).maybePop(),
                  onLanguageTap: onLanguageTap,
                  onGovernorateTap: onGovernorateTap ??
                      () => AppNavigator.push(
                        context,
                        const SelectCityScreen(),
                      ),
                  onShareAppTap: onShareAppTap,
                  onDeleteAccountTap: onDeleteAccountTap ??
                      () => AppNavigator.pushReplacement(
                        context,
                        const DeleteAccountScreen(),
                      ),
                  onLogoutTap: onLogoutTap,
                ),
              ),
              ModalBarrier(color: c.scrim, dismissible: false),
              Center(
                child: SettingsConfirmationDialog(
                  title: t(context, 'Logout'),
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
