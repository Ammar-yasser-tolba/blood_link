/// The single user record shared by every screen.
///
/// The model is immutable; changes are made through [UserProvider] and produce
/// a new instance, so widgets can rebuild from one source of truth.
class UserModel {
  const UserModel({
    this.name = '',
    this.mobileNumber = '',
    this.email = '',
    this.bloodGroup = '',
    this.country = '',
    this.city = '',
    this.dateOfBirth,
    this.gender = '',
    this.wantsToDonateBlood = 'Yes',
    this.about = '',
  });

  final String name;
  final String mobileNumber;
  final String email;
  final String bloodGroup;
  final String country;
  final String city;
  final DateTime? dateOfBirth;
  final String gender;
  final String wantsToDonateBlood;
  final String about;

  bool get hasProfileInformation =>
      name.trim().isNotEmpty &&
      mobileNumber.trim().isNotEmpty &&
      bloodGroup.isNotEmpty &&
      country.isNotEmpty &&
      city.isNotEmpty;

  /// The optional Basic Information step is complete once both required
  /// choices are present.
  bool get hasBasicInformation =>
      dateOfBirth != null && gender.trim().isNotEmpty;

  /// Age in whole years, or 0 while no date of birth is selected.
  int get age {
    final birthDate = dateOfBirth;
    if (birthDate == null) return 0;

    final now = DateTime.now();
    var years = now.year - birthDate.year;
    final birthdayNotReached =
        now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day);
    if (birthdayNotReached) years--;
    return years < 0 ? 0 : years;
  }

  UserModel copyWith({
    String? name,
    String? mobileNumber,
    String? email,
    String? bloodGroup,
    String? country,
    String? city,
    DateTime? dateOfBirth,
    String? gender,
    String? wantsToDonateBlood,
    String? about,
  }) {
    return UserModel(
      name: name ?? this.name,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      country: country ?? this.country,
      city: city ?? this.city,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      wantsToDonateBlood: wantsToDonateBlood ?? this.wantsToDonateBlood,
      about: about ?? this.about,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UserModel &&
        other.name == name &&
        other.mobileNumber == mobileNumber &&
        other.email == email &&
        other.bloodGroup == bloodGroup &&
        other.country == country &&
        other.city == city &&
        other.dateOfBirth == dateOfBirth &&
        other.gender == gender &&
        other.wantsToDonateBlood == wantsToDonateBlood &&
        other.about == about;
  }

  @override
  int get hashCode => Object.hash(
    name,
    mobileNumber,
    email,
    bloodGroup,
    country,
    city,
    dateOfBirth,
    gender,
    wantsToDonateBlood,
    about,
  );
}
