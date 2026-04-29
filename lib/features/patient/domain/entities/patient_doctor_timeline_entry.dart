import 'package:equatable/equatable.dart';

class PatientDoctorTimelineEntry extends Equatable {
  const PatientDoctorTimelineEntry({
    required this.entryType,
    required this.title,
    required this.subtitle,
    required this.createdAt,
    this.attachmentUrl,
  });

  final String entryType;
  final String title;
  final String subtitle;
  final DateTime createdAt;
  final String? attachmentUrl;

  @override
  List<Object?> get props => [
    entryType,
    title,
    subtitle,
    createdAt,
    attachmentUrl,
  ];
}
