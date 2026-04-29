import 'package:equatable/equatable.dart';

class DoctorConversation extends Equatable {
  const DoctorConversation({
    required this.id,
    required this.appointmentId,
    required this.appointmentDate,
    required this.appointmentStatus,
    required this.patientId,
    required this.patientName,
    this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  final String id;
  final String appointmentId;
  final DateTime appointmentDate;
  final String appointmentStatus;
  final String patientId;
  final String patientName;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  @override
  List<Object?> get props => [
    id,
    appointmentId,
    appointmentDate,
    appointmentStatus,
    patientId,
    patientName,
    lastMessage,
    lastMessageAt,
    unreadCount,
  ];
}
