class HospitalCatalogItem {
  const HospitalCatalogItem({
    required this.hospitalId,
    required this.hospitalName,
    this.hospitalAddress,
    this.hospitalPhone,
    required this.specialtiesCount,
    required this.doctorsCount,
  });

  final String hospitalId;
  final String hospitalName;
  final String? hospitalAddress;
  final String? hospitalPhone;
  final int specialtiesCount;
  final int doctorsCount;
}
