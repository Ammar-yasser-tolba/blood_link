import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_routes.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../core/app_validators.dart';
import '../core/text_controller_sync.dart';
import '../core/user_provider.dart';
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

  @override
  void initState() {
    super.initState();
    _users = context.read<UserProvider>();
    _mobileController = TextEditingController(text: _users.user.mobileNumber);
    _users.addListener(_syncFromSharedState);
  }

  void _syncFromSharedState() {
    syncTextController(_mobileController, _users.user.mobileNumber);
  }

  @override
  void dispose() {
    _users.removeListener(_syncFromSharedState);
    _mobileController.dispose();
    super.dispose();
  }

  void _onSendPressed() {
    final error = AppValidators.mobile(_mobileController.text);
    setState(() => _mobileError = error);
    if (error != null) return;

    // The verification screen reads this number from the shared state.
    _users.updateMobileNumber(_mobileController.text.trim());
    Navigator.of(context).pushNamed(AppRoutes.verificationCode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            const AuthTopBar(title: 'Forget Password'),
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
                      label: 'Mobile Number',
                      hint: 'Type Number',
                      controller: _mobileController,
                      errorText: _mobileError,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      onChanged: _users.updateMobileNumber,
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
              child: PrimaryButton(label: 'Send', onPressed: _onSendPressed),
            ),
          ],
        ),
      ),
    );
  }
}
