import 'package:equatable/equatable.dart';

class PatientAppointment extends Equatable {
  const PatientAppointment({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.appointmentDate,
    required this.status,
    this.notes,
    this.hospitalId,
    this.specializationName,
  });

  final String id;
  final String doctorId;
  final String doctorName;
  final DateTime appointmentDate;
  final String status;
  final String? notes;
  final String? hospitalId;
  final String? specializationName;

  @override
  List<Object?> get props => [
    id,
    doctorId,
    doctorName,
    appointmentDate,
    status,
    notes,
    hospitalId,
    specializationName,
  ];
}
