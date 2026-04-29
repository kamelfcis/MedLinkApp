import '../entities/doctor_conversation.dart';
import '../entities/doctor_care_history.dart';
import '../entities/doctor_message.dart';
import '../entities/doctor_queue_item.dart';

abstract class DoctorRepository {
  Future<List<DoctorQueueItem>> fetchQueue(String doctorId);
  Stream<List<DoctorQueueItem>> watchQueue(String doctorId);
  Future<void> updateAppointmentStatus({
    required String appointmentId,
    required String doctorId,
    required String status,
  });
  Future<List<DoctorConversation>> fetchConversations(String doctorId);
  Future<List<DoctorMessage>> fetchMessages(String conversationId);
  Stream<List<DoctorMessage>> watchMessages(String conversationId);
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String messageText,
  });
  Future<void> markConversationAsRead({
    required String conversationId,
    required String viewerId,
  });
  Future<String> ensureAppointmentConversation({
    required String appointmentId,
    required String actorId,
  });
  Future<void> addDiagnosis({
    required String doctorId,
    required String patientId,
    required String diagnosis,
    required String notes,
  });
  Future<void> addPrescription({
    required String doctorId,
    required String patientId,
    required String medicationName,
    required String dosage,
    required String duration,
    required String instructions,
  });
  Future<void> addLabTest({
    required String doctorId,
    required String patientId,
    required String testName,
    required String resultValue,
    List<int>? attachmentBytes,
    String? attachmentFileName,
    String? attachmentMimeType,
  });
  Future<void> addScan({
    required String doctorId,
    required String patientId,
    required String scanType,
    required String fileUrl,
    required String notes,
    List<int>? attachmentBytes,
    String? attachmentFileName,
    String? attachmentMimeType,
  });
  Future<DoctorCareHistory> fetchCareHistory({
    required String doctorId,
    required String patientId,
  });
}
