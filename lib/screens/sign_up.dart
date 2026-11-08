import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_routes.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/auth_form_controller.dart';
import '../core/auth_session.dart';
import '../core/text_controller_sync.dart';
import '../core/user_provider.dart';
import '../widgets/auth_widgets.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  late final UserProvider _users;
  late final AuthFormController _form;

  @override
  void initState() {
    super.initState();
    _users = context.read<UserProvider>();
    _form = AuthFormController(
      initialName: _users.user.name,
      initialMobile: _users.user.mobileNumber,
    );
    _users.addListener(_syncFromSharedState);
  }

  /// Mirrors values changed elsewhere into this screen's input buffers, so the
  /// form always shows the shared user record.
  void _syncFromSharedState() {
    syncTextController(_form.nameController, _users.user.name);
    syncTextController(_form.mobileController, _users.user.mobileNumber);
  }

  @override
  void dispose() {
    _users.removeListener(_syncFromSharedState);
    _form.dispose();
    super.dispose();
  }

  void _onSignUpPressed() {
    FocusManager.instance.primaryFocus?.unfocus();

    final isValid = _form.validate(requireName: true);
    setState(() {});

    if (!isValid) return;

    final signedUp = AuthSession.signUp(
      name: _form.nameController.text,
      mobile: _form.mobileController.text,
      password: _form.passwordController.text,
    );
    if (!signedUp || !mounted) return;

    _users.updateName(_form.nameController.text.trim());
    _users.updateMobileNumber(_form.mobileController.text.trim());

    // The next design in the flow is the profile setup screen.
    Navigator.of(context).pushNamed(AppRoutes.profileSetup);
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
                  padding: const EdgeInsets.all(AppSizes.pagePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ----- Title + subtitle -----
                      const Text(
                        'Create an account',
                        style: AppTextStyles.screenTitle,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Create your account and fill in the form below to get started',
                        style: AppTextStyles.body,
                      ),
                      const SizedBox(height: 24),

                      // ----- Fields -----
                      LabeledTextField(
                        label: 'Name',
                        hint: 'Type name',
                        controller: _form.nameController,
                        errorText: _form.nameError,
                        onChanged: _users.updateName,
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
                        onChanged: _users.updateMobileNumber,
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
                        onTap: () => Navigator.of(context).maybePop(),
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
