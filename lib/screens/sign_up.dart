import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_colors.dart';
import '../core/auth_form_controller.dart';
import '../navigation/app_flow.dart';
import '../core/auth_session.dart';
import '../widgets/auth_widgets.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = AuthFormController();

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _onSignUpPressed() {
    FocusManager.instance.primaryFocus?.unfocus();

    var isValid = false;
    setState(() => isValid = _form.validate(requireName: true));
    if (!isValid) return;

    final signedUp = AuthSession.signUp(
      name: _form.nameController.text,
      mobile: _form.mobileController.text,
      password: _form.passwordController.text,
    );
    if (!signedUp || !mounted) return;

    // TODO(backend): remove when Firebase is added
    AppFlow.resetTo(context, AppFlow.inbox());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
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
                        'Create an account',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Create your account and fill in the form below to get started',
                        style: TextStyle(fontSize: 14, color: AppColors.text),
                      ),
                      const SizedBox(height: 24),

                      // ----- Fields -----
                      LabeledTextField(
                        label: 'Name',
                        hint: 'Type name',
                        controller: _form.nameController,
                        errorText: _form.nameError,
                      ),
                      const SizedBox(height: 16),
                      LabeledTextField(
                        label: 'Mobile Number',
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
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: 'Sign Up',
                        onPressed: _onSignUpPressed,
                      ),
                      const SizedBox(height: 24),

                      // ----- OR divider + social logins -----
                      const OrDivider('OR login with'),
                      const SizedBox(height: 24),
                      const SocialButtonsRow(),
                      const SizedBox(height: 24),

                      // ----- Bottom link -> back to Login -----
                      BottomLinkRow(
                        question: 'Already have an account?',
                        actionLabel: 'Login',
                        onTap: () => AppFlow.pushScreen(context, AppFlow.login()),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
