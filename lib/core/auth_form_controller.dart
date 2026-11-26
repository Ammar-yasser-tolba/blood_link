import 'package:flutter/material.dart';

import 'app_validators.dart';

/// Holds the text controllers + error messages + validation logic for the auth
/// forms. The actual user values live in [UserProvider]; these controllers are
/// only the editing buffers for the current screen.
class AuthFormController {
  AuthFormController({
    String initialName = '',
    String initialEmail = '',
    String initialMobile = '',
  })  : nameController = TextEditingController(text: initialName),
        emailController = TextEditingController(text: initialEmail),
        mobileController = TextEditingController(text: initialMobile),
        passwordController = TextEditingController();

  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController mobileController;
  final TextEditingController passwordController;

  String? nameError;
  String? emailError;
  String? mobileError;
  String? passwordError;

  /// Validates the requested fields. Returns true only if everything checked
  /// is valid. Set [requireName] on Sign Up; set [requireMobile] on Sign Up
  /// (mobile is optional at Login since it uses email).
  bool validate({bool requireName = false, bool requireMobile = false}) {
    nameError = requireName ? AppValidators.name(nameController.text) : null;
    emailError = AppValidators.email(emailController.text);
    mobileError =
        requireMobile ? AppValidators.mobile(mobileController.text) : null;
    passwordError = AppValidators.password(passwordController.text);

    return nameError == null &&
        emailError == null &&
        mobileError == null &&
        passwordError == null;
  }

  void dispose() {
    nameController.dispose();
    emailController.dispose();
    mobileController.dispose();
    passwordController.dispose();
  }
}
