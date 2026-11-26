/// SINGLE source of truth for country/city (and related) option lists.
///
/// Used by profile setup, Create Request and every country/city picker so
/// the catalogues can never disagree. Egyptian demo content: the app
/// targets Egypt, so the country list leads with Egypt.
const List<String> profileGenderOptions = <String>['Male', 'Female', 'Other'];

const List<String> profileDonateOptions = <String>['Yes', 'No'];

const List<String> profileCountryOptions = <String>[
  'Egypt',
  'Saudi Arabia',
  'United Arab Emirates',
  'Kuwait',
  'Qatar',
  'Jordan',
];

/// Cities per country — the ONLY city catalogue in the app.
const Map<String, List<String>> profileCitiesByCountry =
    <String, List<String>>{
  'Egypt': <String>[
    'Cairo',
    'Giza',
    'Alexandria',
    'Qalyubia',
    'Sharqia',
    'Dakahlia',
    'Gharbia',
    'Monufia',
    'Beheira',
    'Kafr El Sheikh',
    'Damietta',
    'Port Said',
    'Ismailia',
    'Suez',
    'Faiyum',
    'Beni Suef',
    'Minya',
    'Asyut',
    'Sohag',
    'Qena',
    'Luxor',
    'Aswan',
    'Red Sea',
    'New Valley',
    'Matrouh',
    'North Sinai',
    'South Sinai',
  ],
  'Saudi Arabia': <String>[
    'Riyadh',
    'Jeddah',
    'Dammam',
    'Mecca',
    'Medina',
  ],
  'United Arab Emirates': <String>[
    'Dubai',
    'Abu Dhabi',
    'Sharjah',
    'Al Ain',
  ],
  'Kuwait': <String>['Kuwait City', 'Hawalli', 'Salmiya'],
  'Qatar': <String>['Doha', 'Al Rayyan', 'Al Wakrah'],
  'Jordan': <String>['Amman', 'Zarqa', 'Irbid'],
};

/// Flat city list kept for callers that show all cities (defaults to the
/// first country's cities when [country] is null/unknown).
List<String> profileCitiesFor([String? country]) {
  final String key =
      (country != null && profileCitiesByCountry.containsKey(country))
          ? country
          : profileCountryOptions.first;
  return profileCitiesByCountry[key] ?? const <String>[];
}
