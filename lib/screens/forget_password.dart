import 'package:flutter/material.dart';

import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/app_validators.dart';
import '../l10n/app_strings.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  late final TextEditingController _emailController;
  String? _emailError;
  bool _busy = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _onSendPressed() async {
    final error = AppValidators.email(_emailController.text);
    setState(() {
      _emailError = error;
      _authError = null;
    });
    if (error != null) return;

    setState(() => _busy = true);
    final String? sendError = await AuthService.sendPasswordReset(
      _emailController.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (sendError != null) {
      setState(() => _authError = authErrorText(context, sendError));
      return;
    }

    // Real reset email sent — back to Sign In (flow: 08 -> 05).
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t(context, 'Reset link sent! Check your email.'))),
    );
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(title: t(context, 'Forget Password')),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t(
                        context,
                        'Enter your email address and we will send you a link to reset your password.',
                      ),
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 24),
                    LabeledTextField(
                      label: t(context, 'Email'),
                      hint: t(context, 'Email'),
                      controller: _emailController,
                      errorText: _emailError,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                    ),
                  ],
                ),
              ),
            ),
            // Button pinned at the bottom like the design
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                0,
                AppSizes.pagePadding,
                AppSizes.pagePadding,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_authError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _authError!,
                        style: AppTextStyles.body.copyWith(
                          color: Colors.red.shade700,
                        ),
                      ),
                    ),
                  PrimaryButton(
                    label: t(context, 'Send'),
                    onPressed: _onSendPressed,
                    loading: _busy,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
