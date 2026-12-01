/// One donor row shown on the Blood Donar list.
///
/// UI-only placeholder model for the sample list. The later backend task can
/// replace the sample data with real donor records.
class DonorModel {
  const DonorModel({
    this.id,
    this.ownerId,
    required this.name,
    required this.phoneNumber,
    required this.bloodGroup,
    this.city,
    this.available = true,
    this.lastDonationAt,
    this.donationCount = 0,
    this.availableDays = const <int>[],
    this.availableFrom,
    this.availableTo,
    this.ratingSum = 0,
    this.ratingCount = 0,
  });

  final String? id;
  final String? ownerId;
  final String name;
  final String phoneNumber;
  final String bloodGroup;
  final String? city;
  final bool available;

  /// When this donor last completed a donation (stamped by the request
  /// owner on fulfilment). Null until the first completed donation.
  final DateTime? lastDonationAt;

  /// Completed donations count, maintained on the donors doc at
  /// fulfilment. Drives badge levels and the verified-donor mark.
  final int donationCount;

  /// Donor availability schedule (F17). [availableDays] holds ISO
  /// weekday numbers (1=Mon..7=Sun); empty means every day.
  /// [availableFrom]/[availableTo] are "HH:mm" 24h strings; null means
  /// the whole day.
  final List<int> availableDays;
  final String? availableFrom;
  final String? availableTo;

  /// Aggregated requester ratings (T2): sum and count of 1-5 star
  /// ratings left by request owners on fulfilled requests.
  final int ratingSum;
  final int ratingCount;

  /// Average rating 0-5, or null when the donor has no ratings yet.
  double? get ratingAvg =>
      ratingCount > 0 ? ratingSum / ratingCount : null;

  /// Verified donor = at least one fulfilled donation as pledger.
  bool get isVerified => donationCount > 0;

  /// True when [at] falls inside the donor's declared schedule.
  /// Semantics: an empty day list = every day; a missing/unparseable
  /// time bound = open-ended on that side; from == to = all day (a
  /// zero-length window is meaningless — legacy docs used it for
  /// "available all day"). Overnight ranges wrap past midnight.
  bool isAvailableAt(DateTime at) {
    // The master `available` toggle gates EVERYTHING — callers checking
    // only the schedule used to treat a donor who switched availability
    // off as bookable.
    if (!available) return false;
    // Normalize like the availability label: only weekdays 1..7 count,
    // and an all-invalid list means "every day" on BOTH surfaces (the
    // card would otherwise say Every day while this never matched).
    final List<int> validDays = availableDays
        .where((int d) => d >= 1 && d <= 7)
        .toList(growable: false);
    if (validDays.isNotEmpty && !validDays.contains(at.weekday)) {
      return false;
    }
    final String? from = availableFrom;
    final String? to = availableTo;
    if (from == null && to == null) return true;
    final int now = at.hour * 60 + at.minute;
    final int? f = from == null ? null : _minutesOfDay(from);
    final int? t = to == null ? null : _minutesOfDay(to);
    // A bound that is PRESENT but unparseable ("25:99") must NOT degrade
    // to open-ended — that marked a corrupt schedule available 24/7.
    // Conservative: malformed bound = not available.
    if ((from?.isNotEmpty == true && f == null) ||
        (to?.isNotEmpty == true && t == null)) {
      return false;
    }
    if (f == null && t == null) return true;
    if (f != null && t != null && f == t) return true;
    if (f == null) return now <= t!;
    if (t == null) return now >= f;
    return f <= t ? (now >= f && now <= t) : (now >= f || now <= t);
  }

  static int? _minutesOfDay(String hhmm) {
    final List<String> parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final int? h = int.tryParse(parts[0]);
    final int? m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }
}
