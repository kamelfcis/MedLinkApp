import 'package:equatable/equatable.dart';

class DoctorQueueItem extends Equatable {
  const DoctorQueueItem({
    required this.appointmentId,
    required this.patientId,
    required this.patientName,
    this.patientImageUrl,
    required this.appointmentDate,
    required this.status,
    this.notes,
    this.hospitalId,
    this.specializationName,
  });

  final String appointmentId;
  final String patientId;
  final String patientName;
  final String? patientImageUrl;
  final DateTime appointmentDate;
  final String status;
  final String? notes;
  final String? hospitalId;
  final String? specializationName;

  @override
  List<Object?> get props => [
    appointmentId,
    patientId,
    patientName,
    patientImageUrl,
    appointmentDate,
    status,
    notes,
    hospitalId,
    specializationName,
  ];
}
