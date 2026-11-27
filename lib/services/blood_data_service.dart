import '../core/donor_model.dart';
import '../models/blood_request_model.dart';

/// Central mock-data source for everything blood-related: requests, donors,
/// blood groups, tags and the compatibility matrix.
///
/// Every screen that lists or searches blood requests/donors reads from here
/// instead of keeping its own copy. When Firebase is added, only the inside
/// of this class changes — screens keep calling the same getters/methods.
class BloodDataService {
  BloodDataService._();

  // ---------------------------------------------------------------------------
  // Blood groups
  // ---------------------------------------------------------------------------

  /// The 8 ABO/Rh groups in display order (positive groups first, as in the
  /// Blood Group grid on Home and Search).
  static const List<String> bloodGroups = <String>[
    'A+',
    'B+',
    'AB+',
    'O+',
    'A-',
    'B-',
    'AB-',
    'O-',
  ];

  /// Order used by the Compatibility matrix (negative groups first).
  static const List<String> compatibilityGroups = <String>[
    'O-',
    'O+',
    'A-',
    'A+',
    'B-',
    'B+',
    'AB-',
    'AB+',
  ];

  /// Donor groups compatible with each recipient group, indexed by
  /// [compatibilityGroups].
  static const List<List<String>> compatibleDonors = <List<String>>[
    <String>['O-'], // O- recipient
    <String>['O-', 'O+'], // O+
    <String>['O-', 'A-'], // A-
    <String>['O-', 'O+', 'A-', 'A+'], // A+
    <String>['O-', 'B-'], // B-
    <String>['O-', 'O+', 'B-', 'B+'], // B+
    <String>['O-', 'A-', 'B-', 'AB-'], // AB-
    <String>['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'], // AB+
  ];

  static bool canDonate(String donorGroup, String recipientGroup) {
    final int recipientIndex = compatibilityGroups.indexOf(recipientGroup);
    if (recipientIndex < 0) return false;
    return compatibleDonors[recipientIndex].contains(donorGroup);
  }

  // ---------------------------------------------------------------------------
  // Tags
  // ---------------------------------------------------------------------------

  /// Tags shown as quick chips on the Search screen ("Best Tags").
  static const List<String> bestTags = <String>['#Baby', '#Oldman', '#Urgents'];

  /// Tags listed on the Tags screen (38) with their request counts.
  static const List<({String title, String subtitle})> allTags =
      <({String title, String subtitle})>[
    (title: '#01d Man', subtitle: '26 glooc Request'),
    (title: '#Maternal mother', subtitle: '26 glooc Request'),
    (title: '#Accident', subtitle: '26 glooc Request'),
    (title: '#BabY', subtitle: '26 glooc Request'),
    (title: '#Oldman', subtitle: '26 glooc Request'),
  ];

  // ---------------------------------------------------------------------------
  // Blood requests (posts)
  // ---------------------------------------------------------------------------

  /// All blood-request posts. This is the single canonical list; the Blood
  /// Request screen, Search screen, results screens, tag details and Home
  /// "Recently Viewed" all derive their rows from it.
  static const List<BloodRequestModel> bloodRequests = <BloodRequestModel>[
    BloodRequestModel(
      title: 'Emergency B+ Blood Needed',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
      city: 'Dhaka',
      contactName: 'Mohamed Ali',
      phone: '+20 100 000 0000',
      bloodType: 'B+',
      description:
          'Patient needs B+ blood urgently for surgery. Any donor in the area '
          'is appreciated. Please contact the hospital or the requester '
          'directly for details.',
      tags: <String>['#Baby', '#Oldman', '#Urgents'],
    ),
    BloodRequestModel(
      title: 'Blood Needed for oldman (B+)',
      hospitalName: 'Hospital Name',
      date: '12 Feb 2022',
      city: 'Dhaka',
      contactName: 'Mohamed Ali',
      phone: '+20 100 000 0000',
      bloodType: 'B+',
      description:
          'An elderly patient needs B+ blood for ongoing treatment. Donors '
          'with B+ blood are kindly requested to reach out.',
      tags: <String>['#Oldman'],
    ),
    BloodRequestModel(
      title: 'Urgent O- Blood Request',
      hospitalName: 'Hospital Name',
      date: '10 Feb 2022',
      city: 'Cairo',
      contactName: 'Sara Adel',
      phone: '+20 111 222 3333',
      bloodType: 'O-',
      description:
          'Emergency O- blood needed for a patient in critical condition. '
          'O- donors are rare — please share if you can help.',
      tags: <String>['#Urgents'],
    ),
  ];

  /// Sample entry used when a screen is opened without a specific request.
  static BloodRequestModel get fallbackRequest => bloodRequests.first;

  // ---------------------------------------------------------------------------
  // Donors
  // ---------------------------------------------------------------------------

  /// All registered donors. Used by the Blood Donar list, donor search
  /// results and the Search screen's "Recent Blood Donor" row.
  static const List<DonorModel> donors = <DonorModel>[
    DonorModel(
      name: 'Cameron Williamson',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Jenny Wilson',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Robert Fox',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Ronald Richards',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Dianne Russell',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Courtney Henry',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Arlene',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Donor name',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B+',
    ),
    DonorModel(
      name: 'Theresa Webb',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'O+',
    ),
    DonorModel(
      name: 'Kathryn Murphy',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'A+',
    ),
    DonorModel(
      name: 'Marvin McKinney',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'AB+',
    ),
    DonorModel(
      name: 'Guy Hawkins',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'O-',
    ),
    DonorModel(
      name: 'Kristin Watson',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'B-',
    ),
    DonorModel(
      name: 'Albert Flores',
      phoneNumber: '+88 01818 121212',
      bloodGroup: 'A-',
    ),
  ];

  /// Donors rendered as result cards (name + phone), used by the donor
  /// search results screen.
  static List<BloodRequestModel> donorResults({String? bloodGroup}) {
    return donors
        .where(
          (DonorModel donor) =>
              bloodGroup == null || donor.bloodGroup == bloodGroup,
        )
        .map(
          (DonorModel donor) => BloodRequestModel(
            title: donor.name,
            phone: donor.phoneNumber,
            bloodType: donor.bloodGroup,
          ),
        )
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Queries
  // ---------------------------------------------------------------------------

  /// Requests matching a free-text query (title, hospital, city, blood type
  /// or tag). Empty query returns all requests.
  static List<BloodRequestModel> searchRequests(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return bloodRequests;
    return bloodRequests.where((BloodRequestModel r) {
      return r.title.toLowerCase().contains(q) ||
          (r.hospitalName ?? '').toLowerCase().contains(q) ||
          (r.city ?? '').toLowerCase().contains(q) ||
          r.bloodType.toLowerCase() == q ||
          r.tags.any((String t) => t.toLowerCase().contains(q));
    }).toList(growable: false);
  }

  /// Donors matching a free-text query (name, phone or blood group).
  static List<DonorModel> searchDonors(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return donors;
    return donors.where((DonorModel d) {
      return d.name.toLowerCase().contains(q) ||
          d.phoneNumber.toLowerCase().contains(q) ||
          d.bloodGroup.toLowerCase() == q;
    }).toList(growable: false);
  }

  /// Combined request + donor hits for the general Search results screen.
  /// Donor hits are converted to [BloodRequestModel] so they render through
  /// the same card widget.
  static List<BloodRequestModel> searchAll(String query) {
    final String q = query.trim().toLowerCase();
    final List<BloodRequestModel> results = <BloodRequestModel>[
      ...searchRequests(q),
      ...searchDonors(q).map(
        (DonorModel d) => BloodRequestModel(
          title: d.name,
          phone: d.phoneNumber,
          bloodType: d.bloodGroup,
        ),
      ),
    ];
    return results;
  }

  /// Requests tagged with [tag] (matched without the leading '#',
  /// case-insensitive).
  static List<BloodRequestModel> requestsByTag(String tag) {
    final String normalized = tag.replaceAll('#', '').toLowerCase();
    return bloodRequests.where((BloodRequestModel r) {
      return r.tags.any(
        (String t) => t.replaceAll('#', '').toLowerCase() == normalized,
      );
    }).toList(growable: false);
  }
}
