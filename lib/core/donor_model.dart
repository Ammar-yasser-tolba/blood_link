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

  /// Verified donor = at least one fulfilled donation as pledger.
  bool get isVerified => donationCount > 0;
}
