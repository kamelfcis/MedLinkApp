import 'package:equatable/equatable.dart';

class PatientAllergy extends Equatable {
  const PatientAllergy({
    required this.id,
    required this.allergenName,
    this.reaction,
    this.severity,
    required this.createdAt,
  });

  final String id;
  final String allergenName;
  final String? reaction;
  final String? severity;
  final DateTime createdAt;

  @override
  List<Object?> get props => [id, allergenName, reaction, severity, createdAt];
}
