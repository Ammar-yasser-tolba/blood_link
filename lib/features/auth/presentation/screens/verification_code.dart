import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/core/auth_session.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import 'login_screen.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import '../../data/services/auth_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';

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
  bool _showErrorCard = false;

  /// Resend cooldown — Firebase rate-limits verification emails; spamming
  /// resend produced errors and could delay the real email.
  DateTime _lastResend = DateTime.fromMillisecondsSinceEpoch(0);

  String get _email =>
      FirebaseAuth.instance.currentUser?.email ??
      context.read<UserProvider>().user.email;

  Future<void> _openMailApp() async {
    final Uri uri = Uri(scheme: 'mailto', path: _email);
    try {
      // launchUrl returns false (not throws) when no handler exists —
      // a silent failure leaves the user staring at nothing.
      final bool opened = await launchUrl(uri);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Could not open mail app'))),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Could not open mail app'))),
        );
      }
    }
  }

  Future<void> _resend() async {
    if (_busy) return;
    final Duration since = DateTime.now().difference(_lastResend);
    if (since < const Duration(seconds: 30)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(context,
            'Please wait a moment before resending.')),
      ));
      return;
    }
    _lastResend = DateTime.now();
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
    if (_busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _showErrorCard = false;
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
    } else if (verified == false) {
      setState(() => _showErrorCard = true);
    } else {
      // null = transient failure (network/reload error) — do NOT show the
      // "not verified" card; the user may well have verified already.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Something went wrong. Try again.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            BlTopBar(title: t(context, 'Verification')),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (_showErrorCard) ...<Widget>[
                      const SizedBox(height: 20),
                      BlCard(
                        color: c.badgeUrgentBg,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              t(context, 'Email not verified yet'),
                              style: tt.titleSmall?.copyWith(
                                color: c.badgeUrgentFg,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              t(
                                context,
                                "We couldn't confirm the link. Open it from your inbox, or resend the email.",
                              ),
                              style: tt.bodySmall?.copyWith(
                                color: c.badgeUrgentFg,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ] else
                      const SizedBox(height: 32),
                    // Mail illustration: soft circle + envelope.
                    Center(
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: c.badgeUrgentBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.mark_email_read_outlined,
                          size: 52,
                          color: c.crimson,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      t(context, 'Check your inbox'),
                      textAlign: TextAlign.center,
                      style: tt.displaySmall?.copyWith(color: c.ink),
                    ),
                    const SizedBox(height: 12),
                    Text.rich(
                      TextSpan(
                        style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                        children: <InlineSpan>[
                          TextSpan(
                            text: '${t(context, 'We sent a verification link to')} ',
                          ),
                          TextSpan(
                            text: _email,
                            style: TextStyle(
                              color: c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    BlButton(
                      label: t(context, 'Open mail app'),
                      onPressed: _openMailApp,
                      expanded: true,
                      height: 56,
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        onPressed: _busy ? null : _resend,
                        child: Text(
                          t(context, 'Resend email'),
                          style: tt.labelMedium?.copyWith(color: c.crimson),
                        ),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: _busy ? null : _iHaveVerified,
                        child: Text(
                          t(context, 'I have verified'),
                          style: tt.labelMedium?.copyWith(color: c.crimson),
                        ),
                      ),
                    ),
                    Center(
                      child: TextButton(
                        onPressed: () => AppNavigator.push(
                          context,
                          const _ChangeEmailScreen(),
                        ),
                        child: Text(
                          t(context, 'Wrong address? Change email'),
                          style: tt.labelMedium?.copyWith(color: c.hint),
                        ),
                      ),
                    ),
                    if (_showErrorCard) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        t(
                          context,
                          'Still not verified. Check your spam folder or resend.',
                        ),
                        textAlign: TextAlign.center,
                        style: tt.bodySmall?.copyWith(color: c.hint),
                      ),
                    ],
                    const SizedBox(height: 24),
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

/// "Wrong address? Change email" — lets the user fix a typo'd email by
/// signing out and returning to Sign Up with the correct address.
class _ChangeEmailScreen extends StatefulWidget {
  const _ChangeEmailScreen();

  @override
  State<_ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<_ChangeEmailScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bl.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            BlTopBar(title: t(context, 'Verification')),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        t(
                          context,
                          'Sign out and create the account again with the correct email address.',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: context.bl.inkMuted),
                      ),
                      const SizedBox(height: 20),
                      BlButton(
                        label: t(context, 'Sign out & change email'),
                        onPressed: _busy
                            ? null
                            : () async {
                                if (_busy) return;
                                setState(() => _busy = true);
                                await AuthSession.signOut();
                                if (!context.mounted) return;
                                // Login (not SignUp) as root: SignUp's only exit
                                // is maybePop, which no-ops on the root route.
                                // Login pushes SignUp, whose back link pops
                                // safely back here.
                                AppNavigator.resetTo(
                                  context,
                                  const LoginScreen(),
                                );
                              },
                        expanded: false,
                        height: 52,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
