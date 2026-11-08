import 'package:flutter/material.dart';

import 'app_validators.dart';

/// Holds the text controllers + error messages + validation logic for the auth
/// forms. The actual user values live in [UserProvider]; these controllers are
/// only the editing buffers for the current screen.
class AuthFormController {
  AuthFormController({String initialName = '', String initialMobile = ''})
    : nameController = TextEditingController(text: initialName),
      mobileController = TextEditingController(text: initialMobile),
      passwordController = TextEditingController();

  final TextEditingController nameController;
  final TextEditingController mobileController;
  final TextEditingController passwordController;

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
