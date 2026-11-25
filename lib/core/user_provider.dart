import 'package:flutter/foundation.dart';

import 'user_model.dart';

/// Global source of truth for the signed-in user's data.
///
/// Registered once above [MaterialApp]. Every screen reads and updates the same
/// instance, so changes are visible everywhere immediately.
class UserProvider extends ChangeNotifier {
  UserModel _user = const UserModel();

  UserModel get user => _user;

  void updateName(String value) {
    _replace(_user.copyWith(name: value));
  }

  void updateMobileNumber(String value) {
    _replace(_user.copyWith(mobileNumber: value));
  }

  void updateEmail(String value) {
    _replace(_user.copyWith(email: value));
  }

  void updateBloodGroup(String value) {
    _replace(_user.copyWith(bloodGroup: value));
  }

  /// Changing the country also clears the previously selected city, which may
  /// not belong to the new country.
  void updateCountry(String value) {
    if (_user.country == value) return;
    _replace(_user.copyWith(country: value, city: ''));
  }

  void updateCity(String value) {
    _replace(_user.copyWith(city: value));
  }

  void updateDateOfBirth(DateTime value) {
    _replace(_user.copyWith(dateOfBirth: value));
  }

  void updateGender(String value) {
    _replace(_user.copyWith(gender: value));
  }

  void updateWantsToDonateBlood(String value) {
    _replace(_user.copyWith(wantsToDonateBlood: value));
  }

  void updateAbout(String value) {
    _replace(_user.copyWith(about: value));
  }

  void _replace(UserModel next) {
    if (next == _user) return;
    _user = next;
    notifyListeners();
  }
}
