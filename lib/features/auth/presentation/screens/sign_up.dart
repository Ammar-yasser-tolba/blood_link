import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/core/auth_form_controller.dart';
import '../../data/core/auth_session.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../data/core/text_controller_sync.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../../../account/presentation/screens/privacy_policy_screen.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';
import 'verification_code.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../data/services/user_service.dart';
import '../widgets/auth_widgets.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_field.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  late final UserProvider _users;
  late final AuthFormController _form;
  bool _busy = false;
  bool _agreed = false;
  final TextEditingController _inviteController = TextEditingController();
  String? _authError;
  String? _termsError;

  @override
  void initState() {
    super.initState();
    _users = context.read<UserProvider>();
    _form = AuthFormController(
      initialName: _users.user.name,
      initialEmail: _users.user.email,
      initialMobile: _users.user.mobile,
    );
    _users.addListener(_syncFromSharedState);
  }

  /// Mirrors values changed elsewhere into this screen's input buffers, so the
  /// form always shows the shared user record.
  void _syncFromSharedState() {
    syncTextController(_form.nameController, _users.user.name);
    syncTextController(_form.emailController, _users.user.email);
    syncTextController(_form.mobileController, _users.user.mobile);
  }

  @override
  void dispose() {
    _users.removeListener(_syncFromSharedState);
    _form.dispose();
    _inviteController.dispose();
    super.dispose();
  }

  Future<void> _onSignUpPressed() async {
    if (_busy) return;
    FocusManager.instance.primaryFocus?.unfocus();

    if (!_agreed) {
      setState(() => _termsError =
          t(context, 'Please agree to the Terms of Service and Privacy Policy.'));
      return;
    }
    setState(() => _termsError = null);

    final isValid = _form.validate(requireName: true, requireMobile: true);
    setState(() {
      _authError = null;
    });

    if (!isValid) return;

    setState(() => _busy = true);
    final String? error = await AuthSession.signUp(
      name: _form.nameController.text,
      email: _form.emailController.text,
      mobile: _form.mobileController.text,
      password: _form.passwordController.text,
    );
    if (!mounted) return;
    if (error != null) {
      // _busy stays TRUE through the profile/referral/load awaits below —
      // clearing it here re-enabled the buttons mid-flow and a second
      // tap hit email-already-in-use on the half-created account.
      setState(() {
        _busy = false;
        _authError = authErrorText(context, error);
      });
      return;
    }

    _users.updateProfile(
      name: _form.nameController.text.trim(),
      email: _form.emailController.text.trim(),
      mobile: _form.mobileController.text.trim(),
    );
    // Item 6: the users doc must exist the moment the account is created —
    // write it before the verification gate, then cache the profile locally.
    // Each step is isolated: the auth account + verification email already
    // exist at this point, so a Firestore hiccup must NOT strand the user
    // on this screen (a retry would hit email-already-in-use). Profile
    // setup re-creates/updates the doc downstream.
    try {
      await UserService.createUserDoc(_users.user);
    } catch (e) {
      debugPrint('sign_up createUserDoc failed: $e');
    }
    // F16: optional invite code links this account to its inviter.
    try {
      await UserService.applyReferral(_users, _inviteController.text);
    } catch (e) {
      debugPrint('sign_up applyReferral failed: $e');
    }
    // Reload so the generated inviteCode lands in the provider + cache.
    try {
      await UserService.loadCurrentUser(_users);
      await AppPrefs.setProfileCache(_users.profileCacheMap(ownerUid: FirebaseAuth.instance.currentUser?.uid));
    } catch (e) {
      debugPrint('sign_up loadCurrentUser failed: $e');
    }
    if (!mounted) return;
    setState(() => _busy = false);

    // Flow: Sign Up (06) -> Email verification gate (07).
    AppNavigator.push(context, const VerificationCodeScreen());
  }

  /// Google sign-up/sign-in: Google emails are already verified, so the
  /// account skips the email gate and goes straight to Profile Setup.
  /// The users doc is created when missing — same as any other account.
  Future<void> _onGoogleSignUp() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _authError = null;
    });
    final String? error = await AuthSession.signInWithGoogle();
    if (!mounted) return;
    if (error == 'cancelled') {
      setState(() => _busy = false);
      return;
    }
    if (error != null) {
      setState(() {
        _busy = false;
        _authError = authErrorText(context, error);
      });
      return;
    }
    // Keep _busy through the profile-ensure await, same as email sign-up.
    await UserService.ensureProfileForSocialSignIn(_users);
    if (!mounted) return;
    setState(() => _busy = false);
    AppNavigator.pushReplacement(
      context,
      const ProfileSetupStep1Screen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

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
                // ----- Title + subtitle -----
                Text(
                  t(context, 'Create account'),
                  style: tt.displaySmall?.copyWith(color: c.ink),
                ),
                const SizedBox(height: 12),
                Text(
                  t(context, 'Join 2,480 donors and requesters across Egypt.'),
                  style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: 32),

                // ----- Fields -----
                BlTextField(
                  label: t(context, 'Name'),
                  hint: t(context, 'Type name'),
                  controller: _form.nameController,
                  errorText: _form.nameError,
                  onChanged: (value) => _users.updateProfile(name: value),
                ),
                const SizedBox(height: 20),
                BlTextField(
                  label: t(context, 'Email Address'),
                  hint: t(context, 'Email'),
                  controller: _form.emailController,
                  errorText: _form.emailError,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const <String>[AutofillHints.email],
                  onChanged: (value) => _users.updateProfile(email: value),
                ),
                const SizedBox(height: 20),
                BlTextField(
                  label: t(context, 'Mobile Number'),
                  hint: t(context, 'Type Number'),
                  controller: _form.mobileController,
                  errorText: _form.mobileError,
                  keyboardType: TextInputType.number,
                  prefixIcon: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 14, end: 8),
                    child: Text(
                      '+20',
                      style: tt.bodyMedium?.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
                  onChanged: (value) => _users.updateProfile(mobile: value),
                ),
                const SizedBox(height: 20),
                BlTextField(
                  label: t(context, 'Invite code (optional)'),
                  hint: t(context, 'Type invite code'),
                  controller: _inviteController,
                ),
                const SizedBox(height: 20),
                BlTextField(
                  label: t(context, 'Password'),
                  hint: t(context, 'Password'),
                  controller: _form.passwordController,
                  errorText: _form.passwordError,
                  obscureText: true,
                ),
                const SizedBox(height: 6),
                Text(
                  t(context, 'Minimum 6 characters'),
                  style: tt.bodySmall?.copyWith(color: c.hint),
                ),
                const SizedBox(height: 20),

                // ----- Terms checkbox -----
                InkWell(
                  onTap: () => setState(() {
                    _agreed = !_agreed;
                    _termsError = null;
                  }),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: Checkbox(
                            value: _agreed,
                            onChanged: (v) => setState(() {
                              _agreed = v ?? false;
                              _termsError = null;
                            }),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: tt.bodyMedium?.copyWith(color: c.ink),
                              children: <InlineSpan>[
                                TextSpan(
                                  text: t(context,
                                      'I agree to the Terms of Service and Privacy Policy.'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => AppNavigator.push(
                      context,
                      const PrivacyPolicyScreen(),
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      t(context, 'Privacy Policy'),
                      style: tt.labelMedium?.copyWith(color: c.crimson),
                    ),
                  ),
                ),
                if (_termsError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _termsError!,
                      style: tt.bodySmall?.copyWith(color: c.danger),
                    ),
                  ),
                if (_authError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _authError!,
                      style: tt.bodyMedium?.copyWith(color: c.danger),
                    ),
                  ),
                BlButton(
                  label: t(context, 'Sign Up'),
                  onPressed: _onSignUpPressed,
                  loading: _busy,
                  expanded: true,
                  height: 56,
                ),
                const SizedBox(height: 28),

                // ----- OR divider + Google sign-in -----
                Row(
                  children: <Widget>[
                    Expanded(child: Divider(color: c.divider)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        t(context, 'OR login with'),
                        style: tt.bodySmall?.copyWith(color: c.hint),
                      ),
                    ),
                    Expanded(child: Divider(color: c.divider)),
                  ],
                ),
                const SizedBox(height: 20),
                SocialButtonsRow(
                  onTap: _onGoogleSignUp,
                  busy: _busy,
                ),
                const SizedBox(height: 28),

                // ----- Bottom link -> back to Login -----
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        "${t(context, 'Already have an account?')} ",
                        style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                      ),
                      InkWell(
                        onTap: () => Navigator.of(context).maybePop(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Text(
                            t(context, 'Login'),
                            style: tt.labelMedium?.copyWith(
                              color: c.crimson,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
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
