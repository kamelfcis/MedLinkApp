class HospitalDoctorItem {
  const HospitalDoctorItem({
    required this.doctorId,
    required this.doctorName,
    this.doctorImageUrl,
    required this.doctorVerified,
    required this.specializationId,
    required this.specializationName,
    this.specializationImageUrl,
  });

  final String doctorId;
  final String doctorName;
  final String? doctorImageUrl;
  final bool doctorVerified;
  final String specializationId;
  final String specializationName;
  final String? specializationImageUrl;
}
