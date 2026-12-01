import '../../../../core/utils/date_formatter.dart';

class BloodRequestModel {
  /// Firestore document id (null for local/sample entries).
  final String? id;

  /// uid of the user who created this request.
  final String? ownerId;

  /// Display name of the requester (denormalized for lists/chat).
  final String? ownerName;

  final String title;
  final String? hospitalName;
  final String? date;
  final String? phone;
  final String bloodType;

  /// Extra fields used by the Post Details screen. All optional so existing
  /// list-card usages keep working unchanged.
  final String? city;
  final String? contactName;
  final String? description;
  final String? amount;
  final List<String> tags;

  /// Lifecycle status: 'open' (default), 'fulfilled' or 'closed'.
  /// Closed/fulfilled requests are hidden from everyone except the owner.
  final String status;

  /// Real Firestore timestamps.
  final DateTime? neededBy;
  final DateTime? createdAt;

  /// 'normal' (default) or 'urgent'.
  final String urgency;

  /// T9: 'public' (default) or 'hospital' — hospital requests carry the
  /// issuing hospital's name and show a verified-style chip everywhere.
  final String requestType;

  /// True when this is a hospital-issued request (T9).
  bool get isHospital => requestType == 'hospital';

  /// T11: the needed-by date has passed while the request is still open.
  /// The owner gets a one-time nudge notification; cards show an Expired
  /// state until the owner closes or fulfils it.
  bool get isPastDue {
    final DateTime? by = neededBy;
    if (!(isOpen && by != null)) return false;
    // neededBy is stored at midnight of the needed day — the request is
    // only past due once that whole day has ended, not at 00:00 on it.
    final DateTime endOfNeededDay = DateTime(by.year, by.month, by.day + 1);
    return !endOfNeededDay.isAfter(DateTime.now());
  }

  /// T11: set once the owner has been nuded about [isPastDue].
  final bool expiryNudgeSent;

  /// Campaigns are requests with a unit goal: progress is shown as a ring
  /// (pledgedUnits / campaignGoal) on the Campaigns screens.
  final bool isCampaign;
  final int? campaignGoal;

  /// Optional medical report photos attached by the requester (F14),
  /// stored in Storage under request_reports/{requestId}/.
  final List<String> reportImageUrls;

  /// Denormalized count of donation pledges on this request
  /// (`requests/{id}/pledges` is the source of truth; this mirrors it so
  /// list cards can show "2/3 units" progress without extra reads).
  final int pledgedUnits;

  /// Units confirmed arrived by the request owner (T5): incremented once
  /// per pledger the owner confirms "arrived".
  final int collectedUnits;

  /// Carried only on donor-derived subjects (donor card -> profile/search
  /// results): when that donor last completed a donation.
  final DateTime? lastDonationAt;

  /// Aggregated requester rating carried on donor-derived subjects (T2):
  /// average 0-5 and number of ratings; null/0 when unrated.
  final double? ratingAvg;
  final int ratingCount;

  /// True ONLY on donor-derived subjects (built by
  /// `BloodDataService._donorToResult` / `donorSubject`). Requests always
  /// have a phone, so `phone != null` cannot distinguish them — search
  /// results dispatch donor cards vs request cards on this flag.
  final bool isDonorEntry;

  const BloodRequestModel({
    this.id,
    this.ownerId,
    this.ownerName,
    required this.title,
    this.hospitalName,
    this.date,
    this.phone,
    this.bloodType = 'B+',
    this.city,
    this.contactName,
    this.description,
    this.amount,
    this.tags = const <String>[],
    this.status = 'open',
    this.neededBy,
    this.createdAt,
    this.urgency = 'normal',
    this.requestType = 'public',
    this.expiryNudgeSent = false,
    this.isCampaign = false,
    this.campaignGoal,
    this.reportImageUrls = const <String>[],
    this.pledgedUnits = 0,
    this.collectedUnits = 0,
    this.lastDonationAt,
    this.ratingAvg,
    this.ratingCount = 0,
    this.isDonorEntry = false,
  });

  bool get isDonor => isDonorEntry;

  /// True while the request is publicly visible (open).
  bool get isOpen => status == 'open';

  /// Urgent requests show a red badge on cards and Post Details.
  bool get isUrgent => urgency == 'urgent';

  /// Expired: the needed-by date is more than 7 days in the past. Expired
  /// requests disappear from every public list but stay visible to the
  /// owner in "My Requests" (with an Expired chip) until closed/deleted.
  bool get isExpired {
    final DateTime? by = neededBy;
    if (by == null) return false;
    // neededBy is midnight of the needed day — expiry counts 7 days
    // after that day ENDS (same end-of-day semantics as isPastDue and
    // UrgentCountdownChip), not 7 days after the raw timestamp.
    final DateTime endOfNeededDay =
        DateTime(by.year, by.month, by.day + 1);
    return endOfNeededDay
        .isBefore(DateTime.now().subtract(const Duration(days: 7)));
  }

  /// Visible to [viewerUid] when open and not expired, or always to the
  /// owner (owners keep seeing their own expired/closed requests).
  bool visibleTo(String? viewerUid) =>
      (isOpen && !isExpired) ||
      (ownerId != null && ownerId == viewerUid);

  /// Localized display date: prefers the real [neededBy] timestamp, falls
  /// back to the legacy [date] string for old docs.
  String? dateLabel(String languageCode) {
    if (neededBy != null) return formatDateLocalized(neededBy!, languageCode);
    return date;
  }
}
