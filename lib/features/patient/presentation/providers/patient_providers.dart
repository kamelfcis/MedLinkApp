import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../data/datasources/patient_remote_data_source.dart';
import '../../data/repositories/patient_repository_impl.dart';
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

final patientRemoteDataSourceProvider = Provider<PatientRemoteDataSource>((
  ref,
) {
  return PatientRemoteDataSource(Supabase.instance.client);
});

final patientRepositoryProvider = Provider<PatientRepository>((ref) {
  return PatientRepositoryImpl(ref.watch(patientRemoteDataSourceProvider));
});

final currentPatientIdProvider = Provider<String?>((ref) {
  return Supabase.instance.client.auth.currentUser?.id;
});

final patientAppointmentsProvider = FutureProvider<List<PatientAppointment>>((
  ref,
) async {
  final patientId = ref.watch(currentPatientIdProvider);
  if (patientId == null) return [];
  return ref.watch(patientRepositoryProvider).fetchAppointments(patientId);
});

final patientAppointmentsStreamProvider =
    StreamProvider<List<PatientAppointment>>((ref) {
      final patientId = ref.watch(currentPatientIdProvider);
      if (patientId == null) return Stream.value(const <PatientAppointment>[]);
      return ref.watch(patientRepositoryProvider).watchAppointments(patientId);
    });

final patientTimelineProvider = FutureProvider<List<PatientTimelineItem>>((
  ref,
) async {
  final patientId = ref.watch(currentPatientIdProvider);
  if (patientId == null) return [];
  return ref.watch(patientRepositoryProvider).fetchTimeline(patientId);
});

final patientTimelineDoctorsProvider =
    FutureProvider<List<PatientDoctorTimelineCard>>((ref) async {
      final patientId = ref.watch(currentPatientIdProvider);
      if (patientId == null) return [];
      return ref
          .watch(patientRepositoryProvider)
          .fetchTimelineDoctors(patientId);
    });

final patientTimelineByDoctorProvider =
    FutureProvider.family<List<PatientDoctorTimelineEntry>, String>((
      ref,
      doctorId,
    ) async {
      final patientId = ref.watch(currentPatientIdProvider);
      if (patientId == null) return [];
      return ref
          .watch(patientRepositoryProvider)
          .fetchTimelineByDoctor(patientId: patientId, doctorId: doctorId);
    });

final patientAllergiesProvider = FutureProvider<List<PatientAllergy>>((
  ref,
) async {
  final patientId = ref.watch(currentPatientIdProvider);
  if (patientId == null) return [];
  return ref.watch(patientRepositoryProvider).fetchAllergies(patientId);
});

final patientChronicConditionsProvider =
    FutureProvider<List<PatientChronicCondition>>((ref) async {
      final patientId = ref.watch(currentPatientIdProvider);
      if (patientId == null) return [];
      return ref
          .watch(patientRepositoryProvider)
          .fetchChronicConditions(patientId);
    });

final patientConversationsProvider = FutureProvider<List<PatientConversation>>((
  ref,
) async {
  final patientId = ref.watch(currentPatientIdProvider);
  if (patientId == null) return [];
  return ref.watch(patientRepositoryProvider).fetchConversations(patientId);
});

final patientConversationsStreamProvider =
    StreamProvider<List<PatientConversation>>((ref) {
      final patientId = ref.watch(currentPatientIdProvider);
      if (patientId == null) return Stream.value(const <PatientConversation>[]);
      return Supabase.instance.client
          .from('messages')
          .stream(primaryKey: ['id'])
          .asyncMap(
            (_) => ref
                .read(patientRepositoryProvider)
                .fetchConversations(patientId),
          );
    });

final patientMessagesProvider =
    FutureProvider.family<List<PatientMessage>, String>((ref, conversationId) {
      return ref.watch(patientRepositoryProvider).fetchMessages(conversationId);
    });

final patientMessagesStreamProvider =
    StreamProvider.family<List<PatientMessage>, String>((ref, conversationId) {
      return ref.watch(patientRepositoryProvider).watchMessages(conversationId);
    });

final patientHospitalSearchProvider = StateProvider<String>((ref) => '');
final patientHospitalSpecializationFilterProvider = StateProvider<String?>(
  (ref) => null,
);
final patientHospitalSpecializationNameProvider = StateProvider<String?>(
  (ref) => null,
);

final patientHospitalsCatalogProvider =
    FutureProvider<List<HospitalCatalogItem>>((ref) async {
      final search = ref.watch(patientHospitalSearchProvider);
      final specializationId = ref.watch(
        patientHospitalSpecializationFilterProvider,
      );
      return ref
          .watch(patientRepositoryProvider)
          .fetchHospitalsCatalog(
            search: search.trim().isEmpty ? null : search.trim(),
            specializationId: specializationId,
          );
    });

final patientSpecialtyShowcaseProvider =
    FutureProvider<List<SpecialtyShowcaseItem>>((ref) async {
      return ref.watch(patientRepositoryProvider).fetchSpecialtyShowcase();
    });

final hospitalSpecialtiesProvider =
    FutureProvider.family<List<HospitalSpecialtyItem>, String>((
      ref,
      hospitalId,
    ) {
      return ref
          .watch(patientRepositoryProvider)
          .fetchHospitalSpecialties(hospitalId);
    });

final hospitalDoctorsBySpecialtyProvider =
    FutureProvider.family<
      List<HospitalDoctorItem>,
      ({String hospitalId, String specializationId})
    >((ref, params) {
      return ref
          .watch(patientRepositoryProvider)
          .fetchHospitalDoctorsBySpecialty(
            hospitalId: params.hospitalId,
            specializationId: params.specializationId,
          );
    });

class PatientRefreshController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> refreshAll() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      ref.invalidate(patientAppointmentsProvider);
      ref.invalidate(patientTimelineProvider);
      ref.invalidate(patientTimelineDoctorsProvider);
      ref.invalidate(patientAllergiesProvider);
      ref.invalidate(patientChronicConditionsProvider);
      ref.invalidate(patientConversationsProvider);
      ref.invalidate(patientHospitalsCatalogProvider);
    });
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Unable to refresh patient data.');
    }
  }
}

final patientRefreshControllerProvider =
    AutoDisposeAsyncNotifierProvider<PatientRefreshController, void>(
      PatientRefreshController.new,
    );

class PatientAppointmentBookingController
    extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> book({
    required String patientId,
    required String doctorId,
    required String hospitalId,
    required DateTime appointmentDate,
    String? notes,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(patientRepositoryProvider)
          .createAppointment(
            patientId: patientId,
            doctorId: doctorId,
            hospitalId: hospitalId,
            appointmentDate: appointmentDate,
            notes: notes,
          ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Could not book appointment.');
    }
    ref.invalidate(patientAppointmentsProvider);
  }
}

final patientAppointmentBookingControllerProvider =
    AutoDisposeAsyncNotifierProvider<PatientAppointmentBookingController, void>(
      PatientAppointmentBookingController.new,
    );

class PatientAppointmentDeleteController
    extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> delete({
    required String appointmentId,
    required String patientId,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(patientRepositoryProvider)
          .deleteAppointment(
            appointmentId: appointmentId,
            patientId: patientId,
          ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Could not delete appointment.');
    }
    ref.invalidate(patientAppointmentsProvider);
  }
}

final patientAppointmentDeleteControllerProvider =
    AutoDisposeAsyncNotifierProvider<PatientAppointmentDeleteController, void>(
      PatientAppointmentDeleteController.new,
    );

class PatientMessageSendController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> send({
    required String conversationId,
    required String senderId,
    required String messageText,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(patientRepositoryProvider)
          .sendMessage(
            conversationId: conversationId,
            senderId: senderId,
            messageText: messageText,
          ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Could not send message.');
    }
    ref.invalidate(patientConversationsProvider);
  }
}

final patientMessageSendControllerProvider =
    AutoDisposeAsyncNotifierProvider<PatientMessageSendController, void>(
      PatientMessageSendController.new,
    );

class PatientConversationReadController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> markRead({
    required String conversationId,
    required String viewerId,
  }) async {
    state = await AsyncValue.guard(
      () => ref
          .read(patientRepositoryProvider)
          .markConversationAsRead(
            conversationId: conversationId,
            viewerId: viewerId,
          ),
    );
    ref.invalidate(patientConversationsProvider);
  }
}

final patientConversationReadControllerProvider =
    AutoDisposeAsyncNotifierProvider<PatientConversationReadController, void>(
      PatientConversationReadController.new,
    );

class PatientHealthEntryController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> addAllergy({
    required String patientId,
    required String allergenName,
    String? reaction,
    String? severity,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(patientRepositoryProvider)
          .addAllergy(
            patientId: patientId,
            allergenName: allergenName,
            reaction: reaction,
            severity: severity,
          ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Could not save allergy.');
    }
    ref.invalidate(patientAllergiesProvider);
  }

  Future<void> addChronicCondition({
    required String patientId,
    required String conditionName,
    String? notes,
    DateTime? diagnosedAt,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(patientRepositoryProvider)
          .addChronicCondition(
            patientId: patientId,
            conditionName: conditionName,
            notes: notes,
            diagnosedAt: diagnosedAt,
          ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Could not save chronic condition.');
    }
    ref.invalidate(patientChronicConditionsProvider);
  }
}

final patientHealthEntryControllerProvider =
    AutoDisposeAsyncNotifierProvider<PatientHealthEntryController, void>(
      PatientHealthEntryController.new,
    );
