import 'package:flutter/foundation.dart';

import '../models/user_model.dart';

/// The app-wide source of truth for the signed-in user.
///
/// Registered once above [MaterialApp] so every screen reads and writes the
/// same instance. Nothing is stored in a screen-local copy.
class UserProvider extends ChangeNotifier {
  UserModel _user = const UserModel(name: '');

  UserModel get user => _user;

  void updateProfile({
    String? name,
    String? email,
    String? mobile,
    bool? donateBloodEnabled,
    String? bloodGroup,
    String? country,
    String? city,
    DateTime? dateOfBirth,
    String? gender,
    String? about,
    String? avatarAsset,
  }) {
    _user = _user.copyWith(
      name: name,
      email: email,
      mobile: mobile,
      donateBloodEnabled: donateBloodEnabled,
      bloodGroup: bloodGroup,
      country: country,
      city: city,
      dateOfBirth: dateOfBirth,
      gender: gender,
      about: about,
      avatarAsset: avatarAsset,
    );
    notifyListeners();
  }

  void setDonateBloodEnabled(bool value) {
    if (_user.donateBloodEnabled == value) {
      return;
    }
    _user = _user.copyWith(donateBloodEnabled: value);
    notifyListeners();
  }
}
