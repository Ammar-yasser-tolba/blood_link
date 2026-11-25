import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/auth_form_controller.dart';
import '../core/auth_session.dart';
import '../core/text_controller_sync.dart';
import '../l10n/app_strings.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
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
  late final UserProvider _users;
  late final AuthFormController _form;
  bool _busy = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _users = context.read<UserProvider>();
    _form = AuthFormController(
      initialName: _users.user.name,
      initialMobile: _users.user.mobile,
    );
    _users.addListener(_syncFromSharedState);
  }

  /// Keep this screen's editing buffer in step if the number was changed on
  /// another screen. The shared provider remains the single source of truth.
  void _syncFromSharedState() {
    syncTextController(_form.mobileController, _users.user.mobile);
  }

  @override
  void dispose() {
    _users.removeListener(_syncFromSharedState);
    _form.dispose();
    super.dispose();
  }

  Future<void> _onLoginPressed() async {
    FocusManager.instance.primaryFocus?.unfocus();

    var isValid = false;
    setState(() {
      isValid = _form.validate();
      _authError = null;
    });
    if (!isValid) return;

    setState(() => _busy = true);
    final String? error = await AuthSession.signIn(
      mobile: _form.mobileController.text,
      password: _form.passwordController.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      setState(() => _authError = error);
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
                      label: t(context, 'Mobile'),
                      hint: t(context, 'Type Number'),
                      controller: _form.mobileController,
                      errorText: _form.mobileError,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      onChanged: (value) =>
                          _users.updateProfile(mobile: value),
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
                      alignment: Alignment.centerRight,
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
                      question: "Don't have an account?",
                      actionLabel: 'Signup',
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
