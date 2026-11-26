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
  final List<String> tags;

  /// Lifecycle status: 'open' (default), 'fulfilled' or 'closed'.
  /// Closed/fulfilled requests are hidden from everyone except the owner.
  final String status;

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
    this.tags = const <String>[],
    this.status = 'open',
  });

  bool get isDonor => phone != null;

  /// True while the request is publicly visible (open).
  bool get isOpen => status == 'open';

  /// Visible to [viewerUid] when open, or always to the owner.
  bool visibleTo(String? viewerUid) =>
      isOpen || (ownerId != null && ownerId == viewerUid);
}
