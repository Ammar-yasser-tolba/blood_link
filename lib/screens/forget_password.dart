import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/app_validators.dart';
import '../core/text_controller_sync.dart';
import '../l10n/app_strings.dart';
import '../navigation/app_navigator.dart';
import '../providers/user_provider.dart';
import '../screens/verification_code.dart';
import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  late final UserProvider _users;
  late final TextEditingController _mobileController;
  String? _mobileError;
  bool _busy = false;
  String? _authError;

  @override
  void initState() {
    super.initState();
    _users = context.read<UserProvider>();
    _mobileController = TextEditingController(text: _users.user.mobile);
    _users.addListener(_syncFromSharedState);
  }

  void _syncFromSharedState() {
    syncTextController(_mobileController, _users.user.mobile);
  }

  @override
  void dispose() {
    _users.removeListener(_syncFromSharedState);
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _onSendPressed() async {
    final error = AppValidators.mobile(_mobileController.text);
    setState(() {
      _mobileError = error;
      _authError = null;
    });
    if (error != null) return;

    setState(() => _busy = true);
    final String? sendError = await AuthService.sendPasswordReset(
      _mobileController.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (sendError != null) {
      setState(() => _authError = sendError);
      return;
    }

    // The verification screen reads this number from the shared state.
    _users.updateProfile(mobile: _mobileController.text.trim());
    // Flow: Forget Password (08) -> Verification Code (07) -> back to Sign In.
    AppNavigator.push(
      context,
      const VerificationCodeScreen(forPasswordReset: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(title: t(context, 'Forget Password')),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter your mobile number and we will send you a OTP code to reset your password.',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 24),
                    LabeledTextField(
                      label: t(context, 'Mobile Number'),
                      hint: t(context, 'Type Number'),
                      controller: _mobileController,
                      errorText: _mobileError,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      onChanged: (value) =>
                          _users.updateProfile(mobile: value),
                    ),
                  ],
                ),
              ),
            ),
            // Button pinned at the bottom like the design
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding,
                0,
                AppSizes.pagePadding,
                AppSizes.pagePadding,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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
                    label: t(context, 'Send'),
                    onPressed: _onSendPressed,
                    loading: _busy,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
