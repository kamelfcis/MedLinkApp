import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../data/datasources/doctor_remote_data_source.dart';
import '../../data/repositories/doctor_repository_impl.dart';
import '../../domain/entities/doctor_conversation.dart';
import '../../domain/entities/doctor_care_history.dart';
import '../../domain/entities/doctor_message.dart';
import '../../domain/entities/doctor_queue_item.dart';
import '../../domain/repositories/doctor_repository.dart';

final doctorRemoteDataSourceProvider = Provider<DoctorRemoteDataSource>((ref) {
  return DoctorRemoteDataSource(Supabase.instance.client);
});

final doctorRepositoryProvider = Provider<DoctorRepository>((ref) {
  return DoctorRepositoryImpl(ref.watch(doctorRemoteDataSourceProvider));
});

final currentDoctorIdProvider = Provider<String?>((ref) {
  return Supabase.instance.client.auth.currentUser?.id;
});

final doctorQueueProvider = FutureProvider<List<DoctorQueueItem>>((ref) async {
  final doctorId = ref.watch(currentDoctorIdProvider);
  if (doctorId == null) return [];
  return ref.watch(doctorRepositoryProvider).fetchQueue(doctorId);
});

final doctorQueueStreamProvider = StreamProvider<List<DoctorQueueItem>>((ref) {
  final doctorId = ref.watch(currentDoctorIdProvider);
  if (doctorId == null) return Stream.value(const <DoctorQueueItem>[]);
  return ref.watch(doctorRepositoryProvider).watchQueue(doctorId);
});

final doctorConversationsProvider = FutureProvider<List<DoctorConversation>>((
  ref,
) async {
  final doctorId = ref.watch(currentDoctorIdProvider);
  if (doctorId == null) return [];
  return ref.watch(doctorRepositoryProvider).fetchConversations(doctorId);
});

final doctorConversationsStreamProvider = StreamProvider<List<DoctorConversation>>((
  ref,
) {
  final doctorId = ref.watch(currentDoctorIdProvider);
  if (doctorId == null) return Stream.value(const <DoctorConversation>[]);
  return Supabase.instance.client
      .from('messages')
      .stream(primaryKey: ['id'])
      .asyncMap(
        (_) => ref.read(doctorRepositoryProvider).fetchConversations(doctorId),
      );
});

final doctorMessagesProvider =
    FutureProvider.family<List<DoctorMessage>, String>((ref, conversationId) {
      return ref.watch(doctorRepositoryProvider).fetchMessages(conversationId);
    });

final doctorMessagesStreamProvider =
    StreamProvider.family<List<DoctorMessage>, String>((ref, conversationId) {
      return ref.watch(doctorRepositoryProvider).watchMessages(conversationId);
    });

class DoctorActionController extends AutoDisposeAsyncNotifier<void> {
  DoctorRepository get _repo => ref.read(doctorRepositoryProvider);
  String? get _doctorId => ref.read(currentDoctorIdProvider);

  @override
  Future<void> build() async {}

  Future<void> addDiagnosis({
    required String patientId,
    required String diagnosis,
    required String notes,
  }) async {
    final doctorId = _doctorId;
    if (doctorId == null) throw const AppFailure('Doctor session not found.');
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.addDiagnosis(
        doctorId: doctorId,
        patientId: patientId,
        diagnosis: diagnosis,
        notes: notes,
      ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Unable to add diagnosis.');
    }
    ref.invalidate(doctorQueueProvider);
  }

  Future<void> addPrescription({
    required String patientId,
    required String medicationName,
    required String dosage,
    required String duration,
    required String instructions,
  }) async {
    final doctorId = _doctorId;
    if (doctorId == null) throw const AppFailure('Doctor session not found.');
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.addPrescription(
        doctorId: doctorId,
        patientId: patientId,
        medicationName: medicationName,
        dosage: dosage,
        duration: duration,
        instructions: instructions,
      ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Unable to add prescription.');
    }
  }

  Future<void> addLabTest({
    required String patientId,
    required String testName,
    required String resultValue,
    List<int>? attachmentBytes,
    String? attachmentFileName,
    String? attachmentMimeType,
  }) async {
    final doctorId = _doctorId;
    if (doctorId == null) throw const AppFailure('Doctor session not found.');
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.addLabTest(
        doctorId: doctorId,
        patientId: patientId,
        testName: testName,
        resultValue: resultValue,
        attachmentBytes: attachmentBytes,
        attachmentFileName: attachmentFileName,
        attachmentMimeType: attachmentMimeType,
      ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Unable to add lab test.');
    }
  }

  Future<void> addScan({
    required String patientId,
    required String scanType,
    required String fileUrl,
    required String notes,
    List<int>? attachmentBytes,
    String? attachmentFileName,
    String? attachmentMimeType,
  }) async {
    final doctorId = _doctorId;
    if (doctorId == null) throw const AppFailure('Doctor session not found.');
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.addScan(
        doctorId: doctorId,
        patientId: patientId,
        scanType: scanType,
        fileUrl: fileUrl,
        notes: notes,
        attachmentBytes: attachmentBytes,
        attachmentFileName: attachmentFileName,
        attachmentMimeType: attachmentMimeType,
      ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Unable to add scan.');
    }
  }
}

final doctorActionControllerProvider =
    AutoDisposeAsyncNotifierProvider<DoctorActionController, void>(
      DoctorActionController.new,
    );

class DoctorMessageSendController extends AutoDisposeAsyncNotifier<void> {
  DoctorRepository get _repo => ref.read(doctorRepositoryProvider);
  String? get _doctorId => ref.read(currentDoctorIdProvider);

  @override
  Future<void> build() async {}

  Future<void> send({
    required String conversationId,
    required String messageText,
  }) async {
    final senderId = _doctorId;
    if (senderId == null) throw const AppFailure('Doctor session not found.');
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.sendMessage(
        conversationId: conversationId,
        senderId: senderId,
        messageText: messageText,
      ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Unable to send message.');
    }
    ref.invalidate(doctorConversationsProvider);
  }
}

final doctorMessageSendControllerProvider =
    AutoDisposeAsyncNotifierProvider<DoctorMessageSendController, void>(
      DoctorMessageSendController.new,
    );

class DoctorConversationReadController extends AutoDisposeAsyncNotifier<void> {
  DoctorRepository get _repo => ref.read(doctorRepositoryProvider);
  String? get _doctorId => ref.read(currentDoctorIdProvider);

  @override
  Future<void> build() async {}

  Future<void> markRead({required String conversationId}) async {
    final viewerId = _doctorId;
    if (viewerId == null) return;
    state = await AsyncValue.guard(
      () => _repo.markConversationAsRead(
        conversationId: conversationId,
        viewerId: viewerId,
      ),
    );
    ref.invalidate(doctorConversationsProvider);
  }
}

final doctorConversationReadControllerProvider =
    AutoDisposeAsyncNotifierProvider<DoctorConversationReadController, void>(
      DoctorConversationReadController.new,
    );

class DoctorAppointmentStatusController extends AutoDisposeAsyncNotifier<void> {
  DoctorRepository get _repo => ref.read(doctorRepositoryProvider);
  String? get _doctorId => ref.read(currentDoctorIdProvider);

  @override
  Future<void> build() async {}

  Future<void> updateStatus({
    required String appointmentId,
    required String status,
  }) async {
    final doctorId = _doctorId;
    if (doctorId == null) throw const AppFailure('Doctor session not found.');
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.updateAppointmentStatus(
        appointmentId: appointmentId,
        doctorId: doctorId,
        status: status,
      ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Could not update appointment status.');
    }
    ref.invalidate(doctorQueueProvider);
  }
}

final doctorAppointmentStatusControllerProvider =
    AutoDisposeAsyncNotifierProvider<DoctorAppointmentStatusController, void>(
      DoctorAppointmentStatusController.new,
    );

final doctorCareHistoryProvider =
    FutureProvider.family<DoctorCareHistory, String>((ref, patientId) async {
      final doctorId = ref.watch(currentDoctorIdProvider);
      if (doctorId == null) return DoctorCareHistory.empty();
      return ref.watch(doctorRepositoryProvider).fetchCareHistory(
            doctorId: doctorId,
            patientId: patientId,
          );
    });
