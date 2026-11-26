import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../screens/profile_setup/profile_setup_step1_screen.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

/// Email verification gate shown right after Sign Up (flow screen 07).
///
/// Firebase sent a verification link when the account was created. The user
/// can open the mail app, resend the link, or tap "I have verified" — which
/// reloads the Firebase user and only continues when `emailVerified` is true.
class VerificationCodeScreen extends StatefulWidget {
  const VerificationCodeScreen({super.key});

  @override
  State<VerificationCodeScreen> createState() =>
      _VerificationCodeScreenState();
}

class _VerificationCodeScreenState extends State<VerificationCodeScreen> {
  bool _busy = false;
  String? _error;

  String get _email =>
      FirebaseAuth.instance.currentUser?.email ??
      context.read<UserProvider>().user.email;

  Future<void> _openMailApp() async {
    final Uri uri = Uri(scheme: 'mailto', path: _email);
    try {
      await launchUrl(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Could not open mail app'))),
        );
      }
    }
  }

  Future<void> _resend() async {
    setState(() => _busy = true);
    final String? error = await AuthService.sendVerificationEmail();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? t(context, 'Verification email resent.')
              : authErrorText(context, error),
        ),
      ),
    );
  }

  Future<void> _iHaveVerified() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final bool? verified = await AuthService.reloadEmailVerified();
    if (!mounted) return;
    setState(() => _busy = false);
    if (verified == true) {
      // Flow: Verification (07) -> Profile Setup (09).
      AppNavigator.pushReplacement(
        context,
        const ProfileSetupStep1Screen(),
      );
    } else {
      setState(
        () => _error = t(
          context,
          'Email not verified yet. Please open the link we sent you, then try again.',
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(title: t(context, 'Verify your email')),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        style: AppTextStyles.body,
                        children: [
                          TextSpan(
                            text: '${t(context, 'We sent a verification link to')} ',
                          ),
                          TextSpan(
                            text: _email,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t(
                        context,
                        'Please check your inbox and spam folder, then tap the link to verify your email.',
                      ),
                      style: AppTextStyles.bodyMuted,
                    ),
                    const SizedBox(height: 24),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _error!,
                          style: AppTextStyles.body.copyWith(
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                    PrimaryButton(
                      label: t(context, 'Open mail app'),
                      onPressed: _openMailApp,
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: t(context, 'I have verified'),
                      onPressed: _iHaveVerified,
                      loading: _busy,
                    ),
                    const SizedBox(height: 16),
                    BottomLinkRow(
                      question: t(context, "Did you don't get code?"),
                      actionLabel: t(context, 'Resend email'),
                      onTap: () {
                        if (!_busy) _resend();
                      },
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
