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
import '../screens/verification_code.dart';
import '../services/app_prefs.dart';
import '../services/user_service.dart';
import '../widgets/auth_widgets.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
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
    super.dispose();
  }

  Future<void> _onSignUpPressed() async {
    FocusManager.instance.primaryFocus?.unfocus();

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
    setState(() => _busy = false);
    if (error != null) {
      setState(() => _authError = authErrorText(context, error));
      return;
    }

    _users.updateProfile(
      name: _form.nameController.text.trim(),
      email: _form.emailController.text.trim(),
      mobile: _form.mobileController.text.trim(),
    );
    // Item 6: the users doc must exist the moment the account is created —
    // write it before the verification gate, then cache the profile locally.
    await UserService.createUserDoc(_users.user);
    await AppPrefs.setProfileCache(_users.profileCacheMap());
    if (!mounted) return;

    // Flow: Sign Up (06) -> Email verification gate (07).
    AppNavigator.push(context, const VerificationCodeScreen());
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
                      Text(
                        t(context, 'Create an account'),
                        style: AppTextStyles.screenTitle,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        t(context, 'Create your account and fill in the form below to get started'),
                        style: AppTextStyles.body,
                      ),
                      const SizedBox(height: 24),

                      // ----- Fields -----
                      LabeledTextField(
                        label: t(context, 'Name'),
                        hint: t(context, 'Type name'),
                        controller: _form.nameController,
                        errorText: _form.nameError,
                        onChanged: (value) =>
                            _users.updateProfile(name: value),
                      ),
                      const SizedBox(height: 16),
                      LabeledTextField(
                        label: t(context, 'Email'),
                        hint: t(context, 'Email'),
                        controller: _form.emailController,
                        errorText: _form.emailError,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        onChanged: (value) =>
                            _users.updateProfile(email: value),
                      ),
                      const SizedBox(height: 16),
                      LabeledTextField(
                        label: t(context, 'Mobile Number'),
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
                      const SizedBox(height: 24),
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
                        label: t(context, 'Sign Up'),
                        onPressed: _onSignUpPressed,
                        loading: _busy,
                      ),
                      const SizedBox(height: 24),

                      // ----- OR divider + social logins -----
                      OrDivider(t(context, 'OR login with')),
                      const SizedBox(height: 24),
                      const SocialButtonsRow(),
                      const SizedBox(height: 24),

                      // ----- Bottom link -> back to Login -----
                      BottomLinkRow(
                        question: t(context, 'Already have an account?'),
                        actionLabel: t(context, 'Login'),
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
