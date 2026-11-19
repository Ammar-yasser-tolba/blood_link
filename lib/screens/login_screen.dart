import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_colors.dart';
import '../core/auth_form_controller.dart';
import '../navigation/app_flow.dart';
import '../core/auth_session.dart';
import '../widgets/auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = AuthFormController();

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _onLoginPressed() {
    FocusManager.instance.primaryFocus?.unfocus();

    var isValid = false;
    setState(() => isValid = _form.validate());
    if (!isValid) return;

    final signedIn = AuthSession.signIn(
      mobile: _form.mobileController.text,
      password: _form.passwordController.text,
    );
    if (!signedIn || !mounted) return;

    // TODO(backend): remove when Firebase is added
    AppFlow.resetTo(context, AppFlow.inbox());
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
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ----- Title + subtitle -----
                    const Text(
                      'Welcome to Blood Link!',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Enter your email address and password to login',
                      style: TextStyle(fontSize: 14, color: AppColors.text),
                    ),
                    const SizedBox(height: 24),

                    // ----- Fields -----
                    LabeledTextField(
                      label: 'Mobile',
                      hint: 'Type Number',
                      controller: _form.mobileController,
                      errorText: _form.mobileError,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                    ),
                    const SizedBox(height: 16),
                    LabeledTextField(
                      label: 'Password',
                      hint: 'Password',
                      controller: _form.passwordController,
                      errorText: _form.passwordError,
                      obscureText: true,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => AppFlow.pushScreen(
                          context,
                          AppFlow.forgotPassword(),
                        ),
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(color: AppColors.text),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    PrimaryButton(label: 'Login', onPressed: _onLoginPressed),
                    const SizedBox(height: 24),

                    // ----- OR divider + social logins -----
                    const OrDivider('OR Login with'),
                    const SizedBox(height: 24),
                    const SocialButtonsRow(),
                    const SizedBox(height: 24),

                    // ----- Bottom link -> Sign Up screen -----
                    BottomLinkRow(
                      question: "Don't have an account?",
                      actionLabel: 'Signup',
                      onTap: () => AppFlow.pushScreen(context, AppFlow.signUp()),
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
