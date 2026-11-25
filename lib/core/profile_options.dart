/// Option lists for the profile dropdowns.
///
/// The design only shows the collapsed fields, so the menus themselves are not
/// part of the reference image. These are placeholder catalogues and should be
/// replaced with the real country/city data when it is available.
class ProfileOptions {
  ProfileOptions._();

  static const List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  /// The gender menu is not shown in the design, so this is a placeholder
  /// catalogue until the real options are confirmed.
  static const List<String> genders = ['Male', 'Female'];

  static const List<String> donateBloodOptions = ['Yes', 'No'];

  static const List<String> countries = [
    'Egypt',
    'Saudi Arabia',
    'United Arab Emirates',
    'Kuwait',
    'Qatar',
    'Jordan',
  ];

  static const Map<String, List<String>> citiesByCountry = {
    'Egypt': ['Cairo', 'Alexandria', 'Giza', 'Mansoura', 'Aswan', 'Luxor'],
    'Saudi Arabia': ['Riyadh', 'Jeddah', 'Dammam', 'Mecca', 'Medina'],
    'United Arab Emirates': ['Dubai', 'Abu Dhabi', 'Sharjah', 'Al Ain'],
    'Kuwait': ['Kuwait City', 'Hawalli', 'Salmiya'],
    'Qatar': ['Doha', 'Al Rayyan', 'Al Wakrah'],
    'Jordan': ['Amman', 'Zarqa', 'Irbid'],
  };

  static List<String> citiesFor(String country) {
    return citiesByCountry[country] ?? const [];
  }
}
