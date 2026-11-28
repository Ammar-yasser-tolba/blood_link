import 'package:flutter/material.dart';

import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/auth_form_controller.dart';
import '../core/auth_session.dart';
import '../l10n/app_strings.dart';
import '../navigation/app_navigator.dart';
import '../screens/forget_password.dart';
import '../screens/home/home_screen.dart';
import '../screens/sign_up.dart';
import '../widgets/auth_widgets.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthTopBar(),
              Padding(
                padding: const EdgeInsets.all(AppSizes.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ----- Title + subtitle -----
                    Text(
                      t(context, 'Welcome to Blood Link!'),
                      style: AppTextStyles.screenTitle,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t(context, 'Enter your email address and password to login'),
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 24),

                    // ----- Fields -----
                    LabeledTextField(
                      label: t(context, 'Email'),
                      hint: t(context, 'Email'),
                      controller: _form.emailController,
                      errorText: _form.emailError,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                    ),
                    const SizedBox(height: 16),
                    LabeledTextField(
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
                          style: AppTextStyles.link,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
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
                      label: t(context, 'Login'),
                      onPressed: _onLoginPressed,
                      loading: _busy,
                    ),
                    const SizedBox(height: 24),

                    // ----- OR divider + social logins -----
                    OrDivider(t(context, 'OR Login with')),
                    const SizedBox(height: 24),
                    const SocialButtonsRow(),
                    const SizedBox(height: 24),

                    // ----- Bottom link -> Sign Up screen -----
                    BottomLinkRow(
                      question: t(context, "Don't have an account?"),
                      actionLabel: t(context, 'Signup'),
                      onTap: () =>
                          AppNavigator.push(context, const SignUpScreen()),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
