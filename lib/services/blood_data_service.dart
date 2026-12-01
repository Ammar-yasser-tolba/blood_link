import '../core/donor_model.dart';
import '../models/blood_request_model.dart';

/// Pure helpers for blood data: blood groups, the compatibility matrix and
/// list-based queries. Live data lives in `BloodDataProvider` (Firestore);
/// these functions just filter the lists it hands out.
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
  // List-based queries (operate on whatever list the caller passes)
  // ---------------------------------------------------------------------------

  static BloodRequestModel? requestById(
      List<BloodRequestModel> requests, String? id) {
    if (id == null) return null;
    for (final BloodRequestModel r in requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Fallback used only when Post Details is opened without data (should be
  /// rare now that requests carry ids).
  static BloodRequestModel get fallbackRequest => const BloodRequestModel(
        title: 'Blood request',
        bloodType: 'O+',
      );

  /// Egyptian governorate names in Arabic — lets Arabic queries like
  /// 'القاهرة' match the English governorate values stored in Firestore.
  /// Mirrors [profileGovernorates]; keep both in sync.
  static const Map<String, String> _cityAr = <String, String>{
    'cairo': 'القاهرة',
    'giza': 'الجيزة',
    'alexandria': 'الإسكندرية',
    'qalyubia': 'القليوبية',
    'sharqia': 'الشرقية',
    'dakahlia': 'الدقهلية',
    'gharbia': 'الغربية',
    'monufia': 'المنوفية',
    'beheira': 'البحيرة',
    'kafr el sheikh': 'كفر الشيخ',
    'damietta': 'دمياط',
    'port said': 'بورسعيد',
    'ismailia': 'الإسماعيلية',
    'suez': 'السويس',
    'faiyum': 'الفيوم',
    'beni suef': 'بني سويف',
    'minya': 'المنيا',
    'asyut': 'أسيوط',
    'sohag': 'سوهاج',
    'qena': 'قنا',
    'luxor': 'الأقصر',
    'aswan': 'أسوان',
    'red sea': 'البحر الأحمر',
    'new valley': 'الوادي الجديد',
    'matrouh': 'مطروح',
    'north sinai': 'شمال سيناء',
    'south sinai': 'جنوب سيناء',
    // Legacy free-text city names still found on older documents.
    'mansoura': 'المنصورة',
  };

  /// F20: Arabic-aware normalization for search. Strips tatweel and
  /// diacritics (tashkeel), folds hamza/alef variants (أ إ آ ٱ → ا),
  /// ة→ه, ى→ي, ؤ→و, ئ→ي, then lowercases — so any spelling of a word
  /// matches any other.
  static String normalizeArabic(String input) {
    return input
        .replaceAll(RegExp('[\\u0640\\u064B-\\u065F\\u0670\\u06D6-\\u06ED]'), '')
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .toLowerCase()
        .trim();
  }

  /// Returns [value] plus its cross-language alias (when known),
  /// lowercased, so a single `contains` check matches either language.
  /// Works in BOTH directions: an English stored city expands to its
  /// Arabic alias AND an Arabic stored city ('القاهرة') expands back to
  /// the English key — otherwise Arabic-first docs were invisible to
  /// English queries.
  static String _expand(String value) {
    final String key = value.trim().toLowerCase();
    final String? ar = _cityAr[key];
    if (ar != null) return '$key $ar';
    final String norm = normalizeArabic(value);
    for (final MapEntry<String, String> e in _cityAr.entries) {
      if (normalizeArabic(e.value) == norm) return '$key ${e.key}';
    }
    return key;
  }

  /// Resolves any city/governorate spelling to its canonical ENGLISH
  /// key ('القاهرة' → 'cairo', 'CAIRO' → 'cairo'). Returns the
  /// normalized input unchanged when no alias is known. Public so
  /// directory screens can match Arabic stored cities against English
  /// governorate lists.
  static String cityKey(String? value) {
    if (value == null) return '';
    final String key = value.trim().toLowerCase();
    if (_cityAr.containsKey(key)) return key;
    final String norm = normalizeArabic(value);
    for (final MapEntry<String, String> e in _cityAr.entries) {
      if (normalizeArabic(e.value) == norm) return e.key;
    }
    return norm;
  }

  /// Normalized haystack for a city: English value + Arabic alias,
  /// both spelling-normalized so 'القاهره' finds 'cairo' and vice versa.
  static String _cityHaystack(String? city) {
    if (city == null || city.trim().isEmpty) return '';
    return normalizeArabic(_expand(city));
  }

  /// Requests matching a free-text query (title, hospital, city, blood type,
  /// contact name or tag). Case-insensitive; works with Arabic text.
  static List<BloodRequestModel> searchRequestsIn(
      List<BloodRequestModel> requests, String query) {
    final String q = normalizeArabic(query);
    if (q.isEmpty) return requests;
    return requests.where((BloodRequestModel r) {
      return normalizeArabic(r.title).contains(q) ||
          normalizeArabic(r.hospitalName ?? '').contains(q) ||
          _cityHaystack(r.city).contains(q) ||
          normalizeArabic(r.contactName ?? '').contains(q) ||
          normalizeArabic(r.bloodType) == q ||
          r.tags.any((String t) => normalizeArabic(t).contains(q));
    }).toList(growable: false);
  }

  /// Donors matching a free-text query (name, phone, city or blood group).
  static List<DonorModel> searchDonorsIn(
      List<DonorModel> donors, String query) {
    final String q = normalizeArabic(query);
    // Only AVAILABLE donors are publicly searchable (even with no query).
    final List<DonorModel> pool = donors
        .where((DonorModel d) => d.available)
        .toList(growable: false);
    if (q.isEmpty) return pool;
    return pool.where((DonorModel d) {
      return normalizeArabic(d.name).contains(q) ||
          normalizeArabic(d.phoneNumber).contains(q) ||
          _cityHaystack(d.city).contains(q) ||
          normalizeArabic(d.bloodGroup) == q;
    }).toList(growable: false);
  }

  /// Combined request + donor hits for the general Search results screen.
  static List<BloodRequestModel> searchAllIn(
    List<BloodRequestModel> requests,
    List<DonorModel> donors,
    String query,
  ) {
    final String q = query.trim().toLowerCase();
    final List<BloodRequestModel> results = <BloodRequestModel>[
      ...searchRequestsIn(requests, q),
      ...searchDonorsIn(donors, q).map(_donorToResult),
    ];
    return results;
  }

  static BloodRequestModel _donorToResult(DonorModel d) => BloodRequestModel(
        title: d.name,
        phone: d.phoneNumber,
        bloodType: d.bloodGroup,
        city: d.city,
        ownerId: d.ownerId,
        ownerName: d.name,
        lastDonationAt: d.lastDonationAt,
        ratingAvg: d.ratingAvg,
        ratingCount: d.ratingCount,
        isDonorEntry: true,
      );

  /// Converts a [DonorModel] into the subject shape [ProfileDetailsScreen]
  /// expects (identity + embedded fallback fields).
  static BloodRequestModel donorSubject(DonorModel d) => BloodRequestModel(
        title: d.name,
        ownerName: d.name,
        ownerId: d.ownerId,
        bloodType: d.bloodGroup,
        city: d.city,
        phone: d.phoneNumber,
        lastDonationAt: d.lastDonationAt,
        ratingAvg: d.ratingAvg,
        ratingCount: d.ratingCount,
        isDonorEntry: true,
      );

  /// Donor cards rendered through the request-card widget.
  /// [governorate] scopes results to one Egyptian governorate (case-
  /// insensitive); null/empty means all of Egypt.
  static List<BloodRequestModel> donorResultsFrom(
    List<DonorModel> donors, {
    String? bloodGroup,
    String? governorate,
  }) {
    // Normalize BOTH sides: stored cities may be Arabic or legacy
    // free-text, and the governorate arg may arrive in either language.
    final String? gov =
        governorate == null ? null : cityKey(governorate);
    final bool scoped = gov != null && gov.isNotEmpty;
    final String? group =
        bloodGroup?.trim().toLowerCase();
    final bool groupScoped = group != null && group.isNotEmpty;
    return donors
        .where((DonorModel d) =>
            d.available &&
            (!groupScoped ||
                d.bloodGroup.trim().toLowerCase() == group) &&
            (!scoped || cityKey(d.city) == gov))
        .map(_donorToResult)
        .toList(growable: false);
  }

  /// Requests tagged with [tag] (matched without the leading '#',
  /// case-insensitive).
  static List<BloodRequestModel> requestsByTagIn(
      List<BloodRequestModel> requests, String tag) {
    final String normalized = normalizeArabic(tag.replaceAll('#', ''));
    return requests.where((BloodRequestModel r) {
      return r.tags.any(
        (String t) =>
            normalizeArabic(t.replaceAll('#', '')) == normalized,
      );
    }).toList(growable: false);
  }
}
