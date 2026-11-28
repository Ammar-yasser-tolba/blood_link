import '../core/utils/date_formatter.dart';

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
  });

  bool get isDonor => phone != null;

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
    return by.isBefore(DateTime.now().subtract(const Duration(days: 7)));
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
