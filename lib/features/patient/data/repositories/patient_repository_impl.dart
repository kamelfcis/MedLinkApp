import '../../../../core/errors/error_mapper.dart';
import '../../domain/entities/hospital_catalog_item.dart';
import '../../domain/entities/hospital_doctor_item.dart';
import '../../domain/entities/hospital_specialty_item.dart';
import '../../domain/entities/patient_appointment.dart';
import '../../domain/entities/patient_allergy.dart';
import '../../domain/entities/patient_conversation.dart';
import '../../domain/entities/patient_chronic_condition.dart';
import '../../domain/entities/patient_doctor_timeline_card.dart';
import '../../domain/entities/patient_doctor_timeline_entry.dart';
import '../../domain/entities/patient_message.dart';
import '../../domain/entities/specialty_showcase_item.dart';
import '../../domain/entities/patient_timeline_item.dart';
import '../../domain/repositories/patient_repository.dart';
import '../datasources/patient_remote_data_source.dart';

class PatientRepositoryImpl implements PatientRepository {
  PatientRepositoryImpl(this._remote);

  final PatientRemoteDataSource _remote;

  @override
  Future<List<PatientAppointment>> fetchAppointments(String patientId) async {
    try {
      return await _remote.fetchAppointments(patientId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Stream<List<PatientAppointment>> watchAppointments(String patientId) {
    return _remote.watchAppointments(patientId);
  }

  @override
  Future<List<PatientConversation>> fetchConversations(String patientId) async {
    try {
      return await _remote.fetchConversations(patientId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<PatientMessage>> fetchMessages(String conversationId) async {
    try {
      return await _remote.fetchMessages(conversationId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Stream<List<PatientMessage>> watchMessages(String conversationId) {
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
  Future<List<PatientTimelineItem>> fetchTimeline(String patientId) async {
    try {
      return await _remote.fetchTimeline(patientId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<PatientDoctorTimelineCard>> fetchTimelineDoctors(
    String patientId,
  ) async {
    try {
      return await _remote.fetchTimelineDoctors(patientId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<PatientDoctorTimelineEntry>> fetchTimelineByDoctor({
    required String patientId,
    required String doctorId,
  }) async {
    try {
      return await _remote.fetchTimelineByDoctor(
        patientId: patientId,
        doctorId: doctorId,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<PatientAllergy>> fetchAllergies(String patientId) async {
    try {
      return await _remote.fetchAllergies(patientId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<PatientChronicCondition>> fetchChronicConditions(
    String patientId,
  ) async {
    try {
      return await _remote.fetchChronicConditions(patientId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> addAllergy({
    required String patientId,
    required String allergenName,
    String? reaction,
    String? severity,
  }) async {
    try {
      await _remote.addAllergy(
        patientId: patientId,
        allergenName: allergenName,
        reaction: reaction,
        severity: severity,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> addChronicCondition({
    required String patientId,
    required String conditionName,
    String? notes,
    DateTime? diagnosedAt,
  }) async {
    try {
      await _remote.addChronicCondition(
        patientId: patientId,
        conditionName: conditionName,
        notes: notes,
        diagnosedAt: diagnosedAt,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<HospitalCatalogItem>> fetchHospitalsCatalog({
    String? search,
    String? specializationId,
  }) async {
    try {
      return await _remote.fetchHospitalsCatalog(
        search: search,
        specializationId: specializationId,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<SpecialtyShowcaseItem>> fetchSpecialtyShowcase() async {
    try {
      return await _remote.fetchSpecialtyShowcase();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<HospitalSpecialtyItem>> fetchHospitalSpecialties(
    String hospitalId,
  ) async {
    try {
      return await _remote.fetchHospitalSpecialties(hospitalId);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<HospitalDoctorItem>> fetchHospitalDoctorsBySpecialty({
    required String hospitalId,
    required String specializationId,
  }) async {
    try {
      return await _remote.fetchHospitalDoctorsBySpecialty(
        hospitalId: hospitalId,
        specializationId: specializationId,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> createAppointment({
    required String patientId,
    required String doctorId,
    required String hospitalId,
    required DateTime appointmentDate,
    String? notes,
  }) async {
    try {
      await _remote.createAppointment(
        patientId: patientId,
        doctorId: doctorId,
        hospitalId: hospitalId,
        appointmentDate: appointmentDate,
        notes: notes,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> deleteAppointment({
    required String appointmentId,
    required String patientId,
  }) async {
    try {
      await _remote.deleteAppointment(
        appointmentId: appointmentId,
        patientId: patientId,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }
}
