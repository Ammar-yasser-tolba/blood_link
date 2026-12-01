import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/core/auth_form_controller.dart';
import '../../data/core/auth_session.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import 'forget_password.dart';
import '../../../community/presentation/screens/home/home_screen.dart';
import 'sign_up.dart';
import 'welcome_screen.dart';
import '../../data/services/user_service.dart';
import '../widgets/auth_widgets.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final AuthFormController _form;
  bool _busy = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _form = AuthFormController(
      initialEmail: AuthSession.currentEmail ?? '',
    );
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    // Synchronous re-entry guard — _busy flips inside setState, so a fast
    // double-tap could fire two sign-ins before the rebuild disables it.
    if (_busy) return;
    FocusManager.instance.primaryFocus?.unfocus();

    if (!_form.validate()) {
      setState(() => _authError = null);
      return;
    }

    setState(() {
      _busy = true;
      _authError = null;
    });
    final String? error = await AuthSession.signIn(
      email: _form.emailController.text,
      password: _form.passwordController.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      setState(() => _authError = authErrorText(context, error));
      return;
    }

    AppNavigator.resetTo(context, const HomeScreen());
  }

  /// Google sign-in: same session as email login, then the user doc is
  /// created/found so profile, chat and pledges all work normally.
  Future<void> _onGoogleLogin() async {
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
    // _busy stays set through ensureProfileForSocialSignIn — clearing it
    // early let a second tap start a parallel sign-in/profile write.
    await UserService.ensureProfileForSocialSignIn(
        context.read<UserProvider>());
    if (!mounted) return;
    setState(() => _busy = false);
    AppNavigator.resetTo(context, const HomeScreen());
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
                const SizedBox(height: 24),
                // ----- Title + back link -----
                Text(
                  t(context, 'Welcome'),
                  style: tt.displaySmall?.copyWith(color: c.ink),
                ),
                const SizedBox(height: 8),
                InkWell(
                  // Login is usually the ROOT route (pushReplacement /
                  // resetTo) — maybePop alone would be a dead tap, so
                  // fall back to Welcome when there is nothing to pop.
                  onTap: () {
                    if (Navigator.of(context).canPop()) {
                      Navigator.of(context).maybePop();
                    } else {
                      AppNavigator.resetTo(context, const Welcome());
                    }
                  },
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
                  t(context, 'Sign in to keep saving lives across Egypt.'),
                  style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: 32),

                // ----- Fields -----
                BlTextField(
                  label: t(context, 'Email Address'),
                  hint: t(context, 'Email'),
                  controller: _form.emailController,
                  errorText: _form.emailError,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const <String>[AutofillHints.email],
                ),
                const SizedBox(height: 20),
                BlTextField(
                  label: t(context, 'Password'),
                  hint: t(context, 'Password'),
                  controller: _form.passwordController,
                  errorText: _form.passwordError,
                  obscureText: true,
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => AppNavigator.push(
                      context,
                      const ForgetPasswordScreen(),
                    ),
                    child: Text(
                      t(context, 'Forgot Password?'),
                      style: tt.labelMedium?.copyWith(color: c.crimson),
                    ),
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
                  label: t(context, 'Login'),
                  onPressed: _onLoginPressed,
                  loading: _busy,
                  expanded: true,
                  height: 56,
                ),
                const SizedBox(height: 28),

                // ----- OR divider + social logins -----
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
                  onTap: _onGoogleLogin,
                  busy: _busy,
                ),
                const SizedBox(height: 28),

                // ----- Bottom link -> Sign Up screen -----
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        "${t(context, "Don't have an account?")} ",
                        style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                      ),
                      InkWell(
                        onTap: () =>
                            AppNavigator.push(context, const SignUpScreen()),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Text(
                            t(context, 'Sign Up'),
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
