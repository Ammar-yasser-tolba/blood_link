/// SINGLE source of truth for option lists.
///
/// Egypt is the only country in the app: there is no country picker and no
/// non-Egypt option anywhere. "City" fields actually store an Egyptian
/// governorate — [profileGovernorates] is the ONLY governorate catalogue,
/// used by profile setup, Create Request, filters and pickers so they can
/// never disagree.
const List<String> profileGenderOptions = <String>['Male', 'Female', 'Other'];

const List<String> profileDonateOptions = <String>['Yes', 'No'];

/// The only country value stored on user documents and requests.
const String kCountryEgypt = 'Egypt';

/// The 27 Egyptian governorates — the single governorate list.
const List<String> profileGovernorates = <String>[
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
];
