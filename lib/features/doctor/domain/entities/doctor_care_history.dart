import 'package:equatable/equatable.dart';

class DoctorCareHistory extends Equatable {
  const DoctorCareHistory({
    required this.diagnoses,
    required this.prescriptions,
    required this.labTests,
    required this.scans,
  });

  factory DoctorCareHistory.empty() => const DoctorCareHistory(
    diagnoses: <DoctorDiagnosisHistoryItem>[],
    prescriptions: <DoctorPrescriptionHistoryItem>[],
    labTests: <DoctorLabTestHistoryItem>[],
    scans: <DoctorScanHistoryItem>[],
  );

  final List<DoctorDiagnosisHistoryItem> diagnoses;
  final List<DoctorPrescriptionHistoryItem> prescriptions;
  final List<DoctorLabTestHistoryItem> labTests;
  final List<DoctorScanHistoryItem> scans;

  @override
  List<Object?> get props => [diagnoses, prescriptions, labTests, scans];
}

class DoctorDiagnosisHistoryItem extends Equatable {
  const DoctorDiagnosisHistoryItem({
    required this.diagnosis,
    required this.notes,
    required this.createdAt,
  });

  final String diagnosis;
  final String notes;
  final DateTime createdAt;

  @override
  List<Object?> get props => [diagnosis, notes, createdAt];
}

class DoctorPrescriptionHistoryItem extends Equatable {
  const DoctorPrescriptionHistoryItem({
    required this.medicationName,
    required this.dosage,
    required this.duration,
    required this.instructions,
    required this.createdAt,
  });

  final String medicationName;
  final String dosage;
  final String duration;
  final String instructions;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    medicationName,
    dosage,
    duration,
    instructions,
    createdAt,
  ];
}

class DoctorLabTestHistoryItem extends Equatable {
  const DoctorLabTestHistoryItem({
    required this.testName,
    required this.resultValue,
    this.normalRange,
    this.unit,
    this.fileUrl,
    this.testDate,
    required this.createdAt,
  });

  final String testName;
  final String resultValue;
  final String? normalRange;
  final String? unit;
  final String? fileUrl;
  final DateTime? testDate;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    testName,
    resultValue,
    normalRange,
    unit,
    fileUrl,
    testDate,
    createdAt,
  ];
}

class DoctorScanHistoryItem extends Equatable {
  const DoctorScanHistoryItem({
    required this.scanType,
    this.fileUrl,
    required this.notes,
    this.scanDate,
    required this.createdAt,
  });

  final String scanType;
  final String? fileUrl;
  final String notes;
  final DateTime? scanDate;
  final DateTime createdAt;

  @override
  List<Object?> get props => [scanType, fileUrl, notes, scanDate, createdAt];
}
