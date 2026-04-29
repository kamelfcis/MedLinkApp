class HospitalSpecialtyItem {
  const HospitalSpecialtyItem({
    required this.specializationId,
    required this.specializationName,
    this.specializationImageUrl,
    required this.doctorsCount,
  });

  final String specializationId;
  final String specializationName;
  final String? specializationImageUrl;
  final int doctorsCount;
}
