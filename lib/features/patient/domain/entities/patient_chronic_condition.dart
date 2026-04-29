import 'package:equatable/equatable.dart';

class PatientChronicCondition extends Equatable {
  const PatientChronicCondition({
    required this.id,
    required this.conditionName,
    this.notes,
    this.diagnosedAt,
    required this.createdAt,
  });

  final String id;
  final String conditionName;
  final String? notes;
  final DateTime? diagnosedAt;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, conditionName, notes, diagnosedAt, createdAt];
}
