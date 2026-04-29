class HospitalDirectoryItem {
  const HospitalDirectoryItem({
    required this.hospitalId,
    required this.hospitalName,
    this.hospitalAddress,
    this.hospitalPhone,
    this.specializationId,
    required this.specializationName,
    this.specializationImageUrl,
    required this.doctorId,
    required this.doctorName,
    this.doctorImageUrl,
    required this.doctorVerified,
  });

  final String hospitalId;
  final String hospitalName;
  final String? hospitalAddress;
  final String? hospitalPhone;
  final String? specializationId;
  final String specializationName;
  final String? specializationImageUrl;
  final String doctorId;
  final String doctorName;
  final String? doctorImageUrl;
  final bool doctorVerified;
}
