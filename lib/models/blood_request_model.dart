class BloodRequestModel {
  final String title;
  final String? hospitalName;
  final String? date;
  final String? phone;
  final String bloodType;

  const BloodRequestModel({
    required this.title,
    this.hospitalName,
    this.date,
    this.phone,
    this.bloodType = 'B+',
  });

  bool get isDonor => phone != null;
}
