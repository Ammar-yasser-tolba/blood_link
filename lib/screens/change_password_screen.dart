import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

/// Change-password flow: current password -> re-auth -> updatePassword.
/// Wrong current password changes nothing; all errors are localized.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController _currentController = TextEditingController();
  final TextEditingController _newController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String current = _currentController.text;
    final String next = _newController.text;
    final String confirm = _confirmController.text;

    if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
      setState(() => _error = t(context, 'Please fill the required fields.'));
      return;
    }
    if (next.length < 6) {
      setState(() =>
          _error = t(context, 'Password must be at least 6 characters'));
      return;
    }
    if (next != confirm) {
      setState(() => _error = t(context, 'Passwords do not match'));
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final String? code = await AuthService.changePassword(
      currentPassword: current,
      newPassword: next,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (code != null) {
      setState(() => _error = _errorText(code));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t(context, 'Password changed successfully.'))),
    );
    Navigator.of(context).maybePop();
  }

  String _errorText(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return t(context, 'Wrong current password.');
      case 'weak-password':
        return t(context, 'Password is too weak (min 6 characters).');
      case 'requires-recent-login':
        return t(context,
            'Your session expired. Please re-enter your current password.');
      default:
        return authErrorText(context, code);
    }
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    TextInputAction action = TextInputAction.next,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        obscureText: true,
        textInputAction: action,
        onSubmitted: action == TextInputAction.done ? (_) => _submit() : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTopBar(
              title: t(context, 'Change password'),
              titleStyle:
                  AppTextStyles.listSectionTitle.copyWith(color: Colors.black),
              showDivider: true,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field(
                      label: t(context, 'Current password'),
                      controller: _currentController,
                    ),
                    _field(
                      label: t(context, 'New password'),
                      controller: _newController,
                    ),
                    _field(
                      label: t(context, 'Confirm new password'),
                      controller: _confirmController,
                      action: TextInputAction.done,
                    ),
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: AppTextStyles.body
                            .copyWith(color: Colors.red.shade700),
                      ),
                      const SizedBox(height: 10),
                    ],
                    ElevatedButton(
                      onPressed: _busy ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE53935),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(t(context, 'Save changes')),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
