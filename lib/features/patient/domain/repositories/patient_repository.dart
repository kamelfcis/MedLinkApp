import '../entities/patient_appointment.dart';
import '../entities/patient_conversation.dart';
import '../entities/hospital_catalog_item.dart';
import '../entities/hospital_doctor_item.dart';
import '../entities/hospital_specialty_item.dart';
import '../entities/patient_allergy.dart';
import '../entities/patient_message.dart';
import '../entities/patient_chronic_condition.dart';
import '../entities/patient_doctor_timeline_card.dart';
import '../entities/patient_doctor_timeline_entry.dart';
import '../entities/specialty_showcase_item.dart';
import '../entities/patient_timeline_item.dart';

abstract class PatientRepository {
  Future<List<PatientAppointment>> fetchAppointments(String patientId);
  Stream<List<PatientAppointment>> watchAppointments(String patientId);
  Future<List<PatientTimelineItem>> fetchTimeline(String patientId);
  Future<List<PatientDoctorTimelineCard>> fetchTimelineDoctors(
    String patientId,
  );
  Future<List<PatientDoctorTimelineEntry>> fetchTimelineByDoctor({
    required String patientId,
    required String doctorId,
  });
  Future<List<PatientAllergy>> fetchAllergies(String patientId);
  Future<List<PatientChronicCondition>> fetchChronicConditions(
    String patientId,
  );
  Future<void> addAllergy({
    required String patientId,
    required String allergenName,
    String? reaction,
    String? severity,
  });
  Future<void> addChronicCondition({
    required String patientId,
    required String conditionName,
    String? notes,
    DateTime? diagnosedAt,
  });
  Future<List<PatientConversation>> fetchConversations(String patientId);
  Future<List<PatientMessage>> fetchMessages(String conversationId);
  Stream<List<PatientMessage>> watchMessages(String conversationId);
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
  Future<List<HospitalCatalogItem>> fetchHospitalsCatalog({
    String? search,
    String? specializationId,
  });
  Future<List<SpecialtyShowcaseItem>> fetchSpecialtyShowcase();
  Future<List<HospitalSpecialtyItem>> fetchHospitalSpecialties(
    String hospitalId,
  );
  Future<List<HospitalDoctorItem>> fetchHospitalDoctorsBySpecialty({
    required String hospitalId,
    required String specializationId,
  });
  Future<void> createAppointment({
    required String patientId,
    required String doctorId,
    required String hospitalId,
    required DateTime appointmentDate,
    String? notes,
  });
  Future<void> deleteAppointment({
    required String appointmentId,
    required String patientId,
  });
}
