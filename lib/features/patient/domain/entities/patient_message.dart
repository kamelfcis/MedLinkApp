import 'package:equatable/equatable.dart';

class PatientMessage extends Equatable {
  const PatientMessage({
    required this.id,
    required this.senderId,
    required this.messageText,
    required this.createdAt,
    required this.isRead,
  });

  final String id;
  final String senderId;
  final String messageText;
  final DateTime createdAt;
  final bool isRead;

  @override
  List<Object?> get props => [id, senderId, messageText, createdAt, isRead];
}
