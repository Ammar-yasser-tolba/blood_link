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
    this.emergencyPhone,
    this.emergencyContactName,
    this.avatarAsset = defaultAvatarAsset,
    this.avatarUrl,
    this.avatarPath,
    this.favourites = const <String>[],
    this.inviteCode,
    this.referredByUid,
    this.invitedCount = 0,
    this.supplyScopeAll = false,
    this.isAdmin = false,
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

  /// Optional emergency contact number shown on the SOS screen.
  final String? emergencyPhone;

  /// T16: optional name of the emergency contact, saved in Settings.
  final String? emergencyContactName;
  final String avatarAsset;

  /// Firebase Storage download URL once the photo is uploaded.
  final String? avatarUrl;

  /// Local file path while the picked photo is uploading.
  final String? avatarPath;

  /// Uids of donors the user starred (stored on the user document so they
  /// sync across devices).
  final List<String> favourites;

  /// Referral program (F16): this user's shareable invite code, the uid
  /// of the user who invited them, and how many users they invited.
  final String? inviteCode;
  final String? referredByUid;
  final int invitedCount;

  /// Set ONLY via the Firebase console (`users/{uid}.isAdmin = true`) —
  /// Firestore rules forbid clients from writing this field. Gates the
  /// admin-only announcement composer.
  final bool isAdmin;

  /// Blood Supply card scope (T1): true = "All Egypt", false = "My
  /// governorate". Stored on the user document so every device shows the
  /// same selection and therefore the same live counts.
  final bool supplyScopeAll;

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

  // ---------------------------------------------------------------------------
  // Profile completeness (More-screen meter)
  // ---------------------------------------------------------------------------

  bool get _hasName => name.trim().isNotEmpty;
  bool get _hasMobile => mobile.trim().isNotEmpty;
  bool get _hasBloodGroup =>
      bloodGroup != null && bloodGroup!.trim().isNotEmpty;
  bool get _hasCountry => country != null && country!.trim().isNotEmpty;
  bool get _hasCity => city != null && city!.trim().isNotEmpty;
  bool get _hasDob => dateOfBirth != null;
  bool get _hasGender => gender != null && gender!.trim().isNotEmpty;
  bool get _hasAbout => about != null && about!.trim().isNotEmpty;

  /// Step-1 (Personal Information) fields.
  bool get _step1Complete =>
      _hasName && _hasMobile && _hasBloodGroup && _hasCountry && _hasCity;

  /// Step-2 (Basic Information) fields.
  bool get _step2Complete => _hasDob && _hasGender && _hasAbout;

  /// 0-100 across the 9 completeness checks (5 step-1 + 3 step-2 + photo).
  int get completenessPercent {
    int done = 0;
    for (final bool ok in <bool>[
      _hasName,
      _hasMobile,
      _hasBloodGroup,
      _hasCountry,
      _hasCity,
      _hasDob,
      _hasGender,
      _hasAbout,
      hasCustomAvatar,
    ]) {
      if (ok) done++;
    }
    return (done * 100 / 9).round();
  }

  /// The profile-setup step that fills the first missing group:
  /// 1 = Personal Information, 2 = Basic Information, 3 = photo.
  /// Returns 0 when the profile is complete.
  int get missingProfileStep {
    if (!_step1Complete) return 1;
    if (!_step2Complete) return 2;
    if (!hasCustomAvatar) return 3;
    return 0;
  }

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
    String? emergencyPhone,
    String? emergencyContactName,
    String? avatarAsset,
    String? avatarUrl,
    String? avatarPath,
    List<String>? favourites,
    String? inviteCode,
    String? referredByUid,
    int? invitedCount,
    bool? supplyScopeAll,
    bool? isAdmin,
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
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      emergencyContactName:
          emergencyContactName ?? this.emergencyContactName,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      avatarPath: avatarPath ?? this.avatarPath,
      favourites: favourites ?? this.favourites,
      inviteCode: inviteCode ?? this.inviteCode,
      referredByUid: referredByUid ?? this.referredByUid,
      invitedCount: invitedCount ?? this.invitedCount,
      supplyScopeAll: supplyScopeAll ?? this.supplyScopeAll,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }
}
