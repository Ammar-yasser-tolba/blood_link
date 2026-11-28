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
  });

  final String? id;
  final String? ownerId;
  final String name;
  final String phoneNumber;
  final String bloodGroup;
  final String? city;
  final bool available;
}
