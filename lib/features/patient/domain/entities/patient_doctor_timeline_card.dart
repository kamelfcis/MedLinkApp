import 'package:equatable/equatable.dart';

class PatientDoctorTimelineCard extends Equatable {
  const PatientDoctorTimelineCard({
    required this.doctorId,
    required this.doctorName,
    required this.specializationName,
    this.medicalRecordsCount,
    this.prescriptionsCount,
    this.labTestsCount,
    this.scansCount,
    this.latestEntryAt,
  });

  final String doctorId;
  final String doctorName;
  final String specializationName;
  final int? medicalRecordsCount;
  final int? prescriptionsCount;
  final int? labTestsCount;
  final int? scansCount;
  final DateTime? latestEntryAt;

  @override
  List<Object?> get props => [
    doctorId,
    doctorName,
    specializationName,
    medicalRecordsCount,
    prescriptionsCount,
    labTestsCount,
    scansCount,
    latestEntryAt,
  ];
}
