import 'package:flutter/material.dart';

import '../../data/core/app_validators.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/services/auth_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_field.dart';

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
    if (_busy) return;
    final error = AppValidators.email(_emailController.text);
    setState(() {
      _emailError = error;
      _authError = null;
    });
    if (error != null) return;

    setState(() => _busy = true);
    final String? sendError = await AuthService.sendPasswordReset(
      _emailController.text.trim(),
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
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 16),
                Text(
                  t(context, 'Reset password'),
                  style: tt.displaySmall?.copyWith(color: c.ink),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Transform.scale(
                          scaleX: rtl ? -1 : 1,
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          t(context, 'back'),
                          style: tt.bodyLarge?.copyWith(color: c.ink),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  t(
                    context,
                    "Enter your email address and we'll send you a reset link. The link expires in 30 minutes.",
                  ),
                  style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: 32),
                BlTextField(
                  label: t(context, 'Email Address'),
                  hint: t(context, 'Email'),
                  controller: _emailController,
                  errorText: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const <String>[AutofillHints.email],
                ),
                if (_authError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _authError!,
                      style: tt.bodyMedium?.copyWith(color: c.danger),
                    ),
                  ),
                const SizedBox(height: 8),
                BlButton(
                  label: t(context, 'Send reset link'),
                  onPressed: _onSendPressed,
                  loading: _busy,
                  expanded: true,
                  height: 56,
                ),
                const SizedBox(height: 20),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    child: Text(
                      t(context, 'Back to log in'),
                      style: tt.labelMedium?.copyWith(color: c.crimson),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
