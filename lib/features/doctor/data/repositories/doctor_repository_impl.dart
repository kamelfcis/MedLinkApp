import '../../../../core/errors/error_mapper.dart';
import '../../domain/entities/doctor_conversation.dart';
import '../../domain/entities/doctor_care_history.dart';
import '../../domain/entities/doctor_message.dart';
import '../../domain/entities/doctor_queue_item.dart';
import '../../domain/repositories/doctor_repository.dart';
import '../datasources/doctor_remote_data_source.dart';

class DoctorRepositoryImpl implements DoctorRepository {
  DoctorRepositoryImpl(this._remote);

  final DoctorRemoteDataSource _remote;

  @override
  Future<void> addDiagnosis({
    required String doctorId,
    required String patientId,
    required String diagnosis,
    required String notes,
  }) async {
    try {
      await _remote.addDiagnosis(
        doctorId: doctorId,
        patientId: patientId,
        diagnosis: diagnosis,
        notes: notes,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> addLabTest({
    required String doctorId,
    required String patientId,
    required String testName,
    required String resultValue,
    List<int>? attachmentBytes,
    String? attachmentFileName,
    String? attachmentMimeType,
  }) async {
    try {
      await _remote.addLabTest(
        doctorId: doctorId,
        patientId: patientId,
        testName: testName,
        resultValue: resultValue,
        attachmentBytes: attachmentBytes,
        attachmentFileName: attachmentFileName,
        attachmentMimeType: attachmentMimeType,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> addPrescription({
    required String doctorId,
    required String patientId,
    required String medicationName,
    required String dosage,
    required String duration,
    required String instructions,
  }) async {
    try {
      await _remote.addPrescription(
        doctorId: doctorId,
        patientId: patientId,
        medicationName: medicationName,
        dosage: dosage,
        duration: duration,
        instructions: instructions,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> addScan({
    required String doctorId,
    required String patientId,
    required String scanType,
    required String fileUrl,
    required String notes,
    List<int>? attachmentBytes,
    String? attachmentFileName,
    String? attachmentMimeType,
  }) async {
    try {
      await _remote.addScan(
        doctorId: doctorId,
        patientId: patientId,
        scanType: scanType,
        fileUrl: fileUrl,
        notes: notes,
        attachmentBytes: attachmentBytes,
        attachmentFileName: attachmentFileName,
        attachmentMimeType: attachmentMimeType,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<DoctorConversation>> fetchConversations(String doctorId) async {
    try {
      return await _remote.fetchConversations(doctorId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> markConversationAsRead({
    required String conversationId,
    required String viewerId,
  }) async {
    try {
      await _remote.markConversationAsRead(
        conversationId: conversationId,
        viewerId: viewerId,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<String> ensureAppointmentConversation({
    required String appointmentId,
    required String actorId,
  }) async {
    try {
      return await _remote.ensureAppointmentConversation(
        appointmentId: appointmentId,
        actorId: actorId,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<DoctorMessage>> fetchMessages(String conversationId) async {
    try {
      return await _remote.fetchMessages(conversationId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Stream<List<DoctorMessage>> watchMessages(String conversationId) {
    return _remote.watchMessages(conversationId);
  }

  @override
  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String messageText,
  }) async {
    try {
      await _remote.sendMessage(
        conversationId: conversationId,
        senderId: senderId,
        messageText: messageText,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<DoctorQueueItem>> fetchQueue(String doctorId) async {
    try {
      return await _remote.fetchQueue(doctorId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Stream<List<DoctorQueueItem>> watchQueue(String doctorId) {
    return _remote.watchQueue(doctorId);
  }

  @override
  Future<void> updateAppointmentStatus({
    required String appointmentId,
    required String doctorId,
    required String status,
  }) async {
    try {
      await _remote.updateAppointmentStatus(
        appointmentId: appointmentId,
        doctorId: doctorId,
        status: status,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<DoctorCareHistory> fetchCareHistory({
    required String doctorId,
    required String patientId,
  }) async {
    try {
      return await _remote.fetchCareHistory(
        doctorId: doctorId,
        patientId: patientId,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }
}
