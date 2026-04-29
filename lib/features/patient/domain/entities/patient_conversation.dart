import 'package:equatable/equatable.dart';

class PatientConversation extends Equatable {
  const PatientConversation({
    required this.id,
    required this.appointmentId,
    required this.appointmentDate,
    required this.appointmentStatus,
    required this.doctorId,
    required this.doctorName,
    this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  final String id;
  final String appointmentId;
  final DateTime appointmentDate;
  final String appointmentStatus;
  final String doctorId;
  final String doctorName;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  @override
  List<Object?> get props => [
    id,
    appointmentId,
    appointmentDate,
    appointmentStatus,
    doctorId,
    doctorName,
    lastMessage,
    lastMessageAt,
    unreadCount,
  ];
}
