import 'package:flutter/material.dart';
import 'app_validators.dart';

/// Holds the text controllers + error messages + validation logic.
/// No UI code here, so later you can replace it with Provider / Bloc / etc.
class AuthFormController {
  final nameController = TextEditingController();
  final mobileController = TextEditingController();
  final passwordController = TextEditingController();

  String? nameError;
  String? mobileError;
  String? passwordError;

  /// Validates all fields. Returns true only if everything is valid.
  /// Set [requireName] to true on the Sign Up screen.
  bool validate({bool requireName = false}) {
    nameError = requireName ? AppValidators.name(nameController.text) : null;
    mobileError = AppValidators.mobile(mobileController.text);
    passwordError = AppValidators.password(passwordController.text);

    return nameError == null && mobileError == null && passwordError == null;
  }

  void dispose() {
    nameController.dispose();
    mobileController.dispose();
    passwordController.dispose();
  }
}
