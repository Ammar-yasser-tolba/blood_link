import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/data/services/auth_service.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import 'select_city_screen.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import 'logout_screen.dart';
import 'settings/widgets/confirmation_dialog.dart';
import 'settings/widgets/settings_page_content.dart';

/// Delete Account confirmation shown over the Settings page.
///
/// "Yes" opens a password dialog; deletion only proceeds after Firebase
/// re-authentication succeeds, then removes avatar/doc/content/auth account
/// in order before signing out to Login.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({
    super.key,
    this.onBack,
    this.onLanguageTap,
    this.onGovernorateTap,
    this.onShareAppTap,
    this.onDeleteAccountTap,
    this.onLogoutTap,
    this.onYes,
    this.onNo,
  });

  final VoidCallback? onBack;
  final VoidCallback? onLanguageTap;
  final VoidCallback? onGovernorateTap;
  final VoidCallback? onShareAppTap;
  final VoidCallback? onDeleteAccountTap;
  final VoidCallback? onLogoutTap;
  final VoidCallback? onYes;
  final VoidCallback? onNo;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  void _confirmDelete() {
    // Google-only accounts have no password — they re-authenticate with a
    // fresh Google credential instead of typing a password.
    final bool googleOnly = !AuthService.hasPasswordProvider;
    // The dialog's own context is deactivated once it pops, so the success
    // path needs the parent screen's context for snackbar + navigation.
    final BuildContext parentContext = context;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => googleOnly
          ? _DeleteGoogleDialog(parentContext: parentContext)
          : _DeletePasswordDialog(parentContext: parentContext),
    );
  }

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
                  // Defaults follow the flow: back/No close the dialog, the
                  // embedded Settings rows keep working, and Logout swaps to
                  // the Logout confirmation.
                  onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
                  onLanguageTap: widget.onLanguageTap,
                  onGovernorateTap: widget.onGovernorateTap ??
                      () => AppNavigator.push(
                        context,
                        const SelectCityScreen(),
                      ),
                  onShareAppTap: widget.onShareAppTap,
                  onDeleteAccountTap: widget.onDeleteAccountTap,
                  onLogoutTap: widget.onLogoutTap ??
                      () => AppNavigator.pushReplacement(
                        context,
                        const LogoutScreen(),
                      ),
                ),
              ),
              ModalBarrier(color: c.scrim, dismissible: false),
              Center(
                child: SettingsConfirmationDialog(
                  title: t(context, 'Delete Account'),
                  message: t(
                    context,
                    'Are you Sure, you want to delete account?',
                  ),
                  leftLabel: t(context, 'Yes'),
                  rightLabel: t(context, 'No'),
                  // Flow: Yes -> password dialog -> Sign In (05);
                  // No -> back to Settings.
                  onLeft: widget.onYes ?? _confirmDelete,
                  onRight: widget.onNo ?? () => Navigator.of(context).maybePop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Google re-authentication dialog for Google-only accounts: one tap opens
/// the Google account sheet, then the same deletion pipeline runs.
class _DeleteGoogleDialog extends StatefulWidget {
  const _DeleteGoogleDialog({required this.parentContext});

  final BuildContext parentContext;

  @override
  State<_DeleteGoogleDialog> createState() => _DeleteGoogleDialogState();
}

class _DeleteGoogleDialogState extends State<_DeleteGoogleDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    // Re-entry guard: the button disables on the NEXT frame — two taps
    // in the same frame would both reach here and double-run deletion.
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final String? code = await AuthService.deleteAccountWithGoogle();
    if (!mounted) return;
    if (code == null) {
      Navigator.of(context).pop();
      if (!widget.parentContext.mounted) return;
      ScaffoldMessenger.of(widget.parentContext).showSnackBar(
        SnackBar(content: Text(t(widget.parentContext, 'Account deleted.'))),
      );
      AppNavigator.resetTo(widget.parentContext, const LoginScreen());
      return;
    }
    setState(() {
      _busy = false;
      _error = code == 'cancelled'
          ? t(context, 'Google sign-in was cancelled. Account was not deleted.')
          : t(context, 'Could not delete the account. Please try again.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(
        t(context, 'Delete Account'),
        style: tt.titleMedium?.copyWith(color: c.ink),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t(context,
                'Confirm your identity with Google to delete your account.'),
            style: tt.bodyMedium?.copyWith(color: c.inkMuted),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: tt.bodySmall?.copyWith(color: c.danger),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(t(context, 'Cancel')),
        ),
        TextButton(
          onPressed: _busy ? null : _delete,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  t(context, 'Continue with Google'),
                  style: TextStyle(color: c.danger),
                ),
        ),
      ],
    );
  }
}

/// Password re-authentication dialog shown before account deletion.
class _DeletePasswordDialog extends StatefulWidget {
  const _DeletePasswordDialog({required this.parentContext});

  final BuildContext parentContext;

  @override
  State<_DeletePasswordDialog> createState() => _DeletePasswordDialogState();
}

class _DeletePasswordDialogState extends State<_DeletePasswordDialog> {
  final TextEditingController _passwordController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_busy) return;
    if (_passwordController.text.isEmpty) {
      setState(
        () => _error = t(context, 'Please enter your account password to delete it.'),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final String? code = await AuthService.deleteAccountWithPassword(
      _passwordController.text,
    );
    if (!mounted) return;
    if (code == null) {
      Navigator.of(context).pop();
      if (!widget.parentContext.mounted) return;
      ScaffoldMessenger.of(widget.parentContext).showSnackBar(
        SnackBar(content: Text(t(widget.parentContext, 'Account deleted.'))),
      );
      AppNavigator.resetTo(widget.parentContext, const LoginScreen());
      return;
    }
    setState(() {
      _busy = false;
      _error = _errorText(code);
    });
  }

  String _errorText(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return t(context, 'Wrong password — account was not deleted.');
      case 'delete-failed':
      case 'unknown':
        return t(context, 'Could not delete the account. Please try again.');
      default:
        return authErrorText(context, code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text(
        t(context, 'Delete Account'),
        style: tt.titleMedium?.copyWith(color: c.ink),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t(context, 'Please enter your account password to delete it.'),
            style: tt.bodyMedium?.copyWith(color: c.inkMuted),
          ),
          const SizedBox(height: 12),
          BlTextField(
            controller: _passwordController,
            label: t(context, 'Password'),
            obscureText: true,
            onSubmitted: (_) => _delete(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: tt.bodySmall?.copyWith(color: c.danger),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(t(context, 'Cancel')),
        ),
        TextButton(
          onPressed: _busy ? null : _delete,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  t(context, 'Delete'),
                  style: TextStyle(color: c.danger),
                ),
        ),
      ],
    );
  }
}
