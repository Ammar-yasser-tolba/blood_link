import 'package:flutter/foundation.dart';

/// Single model for the signed-in user's data.
@immutable
class UserModel {
  const UserModel({
    required this.name,
    this.email = '',
    this.mobile = '',
    this.donateBloodEnabled,
    this.bloodGroup,
    this.country,
    this.city,
    this.dateOfBirth,
    this.gender,
    this.about,
    this.avatarAsset = defaultAvatarAsset,
    this.avatarUrl,
    this.avatarPath,
  });

  static const String defaultAvatarAsset = 'assets/images/avatar.png';

  final String name;
  final String email;
  final String mobile;

  /// `null` means the donation preference has not been answered yet.
  final bool? donateBloodEnabled;

  final String? bloodGroup;
  final String? country;
  final String? city;
  final DateTime? dateOfBirth;
  final String? gender;
  final String? about;
  final String avatarAsset;

  /// Firebase Storage download URL once the photo is uploaded.
  final String? avatarUrl;

  /// Local file path while the picked photo is uploading.
  final String? avatarPath;

  int? get age {
    final DateTime? birthDate = dateOfBirth;
    if (birthDate == null) {
      return null;
    }

    final DateTime today = DateTime.now();
    int years = today.year - birthDate.year;
    final bool hasHadBirthday =
        today.month > birthDate.month ||
        (today.month == birthDate.month && today.day >= birthDate.day);
    if (!hasHadBirthday) {
      years--;
    }
    return years < 0 ? 0 : years;
  }

  bool get isPersonalInfoComplete {
    return name.trim().isNotEmpty &&
        mobile.trim().isNotEmpty &&
        bloodGroup != null &&
        bloodGroup!.isNotEmpty &&
        country != null &&
        country!.isNotEmpty &&
        city != null &&
        city!.isNotEmpty;
  }

  bool get isBasicInfoComplete {
    return dateOfBirth != null && gender != null && gender!.isNotEmpty;
  }

  bool get hasCustomAvatar =>
      avatarAsset != defaultAvatarAsset ||
      (avatarUrl != null && avatarUrl!.isNotEmpty) ||
      (avatarPath != null && avatarPath!.isNotEmpty);

  UserModel copyWith({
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
    String? avatarUrl,
    String? avatarPath,
  }) {
    return UserModel(
      name: name ?? this.name,
      email: email ?? this.email,
      mobile: mobile ?? this.mobile,
      donateBloodEnabled: donateBloodEnabled ?? this.donateBloodEnabled,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      country: country ?? this.country,
      city: city ?? this.city,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      about: about ?? this.about,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarPath: avatarPath ?? this.avatarPath,
    );
  }
}
