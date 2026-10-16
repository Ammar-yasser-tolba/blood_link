import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_colors.dart';
import '../core/app_validators.dart';
import '../widgets/auth_widgets.dart';
import 'verification_code.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final _mobileController = TextEditingController();
  String? _mobileError;

  @override
  void dispose() {
    _mobileController.dispose();
    super.dispose();
  }

  void _onSendPressed() {
    // Same mobile rules as Login / Sign Up (reused validator).
    final error = AppValidators.mobile(_mobileController.text);
    setState(() => _mobileError = error);
    if (error != null) return; // invalid -> stay here, error shows under field

    // Valid -> open the OTP screen and pass the number to it.
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            VerificationCodeScreen(phoneNumber: _mobileController.text),
      ),
    );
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
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter your mobile number and we will send you a OTP code to reset your password.',
                      style: TextStyle(fontSize: 14, color: AppColors.text),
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
                    ),
                  ],
                ),
              ),
            ),
            // Button pinned at the bottom like the design
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: PrimaryButton(label: 'Send', onPressed: _onSendPressed),
            ),
          ],
        ),
      ),
    );
  }
}
