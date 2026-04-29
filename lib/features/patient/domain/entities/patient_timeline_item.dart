import 'package:equatable/equatable.dart';

enum TimelineItemType { medicalRecord, prescription, labTest, scan }

class PatientTimelineItem extends Equatable {
  const PatientTimelineItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.createdAt,
    this.detailLines = const <String>[],
    this.attachmentUrl,
  });

  final String id;
  final TimelineItemType type;
  final String title;
  final String subtitle;
  final DateTime createdAt;
  final List<String> detailLines;
  final String? attachmentUrl;

  @override
  List<Object?> get props => [
    id,
    type,
    title,
    subtitle,
    createdAt,
    detailLines,
    attachmentUrl,
  ];
}
