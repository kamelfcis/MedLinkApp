import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/doctor_conversation.dart';
import '../../domain/entities/doctor_care_history.dart';
import '../../domain/entities/doctor_message.dart';
import '../../domain/entities/doctor_queue_item.dart';

class DoctorRemoteDataSource {
  DoctorRemoteDataSource(this._client);

  final SupabaseClient _client;

  String _safeFileName(String fileName) {
    return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  DateTime _asDateTime(dynamic value) {
    if (value is DateTime) return value;
    return DateTime.parse(value.toString());
  }

  String? _extractObjectPath({
    required String bucketId,
    required String? rawUrl,
  }) {
    final raw = rawUrl?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }
    if (!raw.startsWith('http://') && !raw.startsWith('https://')) {
      return raw.startsWith('$bucketId/')
          ? raw.substring(bucketId.length + 1)
          : raw;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null) return null;
    final segments = uri.pathSegments;

    final publicMarker = ['storage', 'v1', 'object', 'public', bucketId];
    final signMarker = ['storage', 'v1', 'object', 'sign', bucketId];

    int findMarkerStart(List<String> marker) {
      for (var i = 0; i <= segments.length - marker.length; i++) {
        var match = true;
        for (var j = 0; j < marker.length; j++) {
          if (segments[i + j] != marker[j]) {
            match = false;
            break;
          }
        }
        if (match) return i + marker.length;
      }
      return -1;
    }

    final publicStart = findMarkerStart(publicMarker);
    if (publicStart >= 0 && publicStart < segments.length) {
      return segments.sublist(publicStart).join('/');
    }
    final signStart = findMarkerStart(signMarker);
    if (signStart >= 0 && signStart < segments.length) {
      return segments.sublist(signStart).join('/');
    }
    final bucketIndex = segments.indexOf(bucketId);
    if (bucketIndex >= 0 && bucketIndex + 1 < segments.length) {
      return segments.sublist(bucketIndex + 1).join('/');
    }
    return null;
  }

  Future<String?> _resolveRenderableStorageUrl({
    required String? rawUrl,
    required String bucketId,
  }) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final objectPath = _extractObjectPath(bucketId: bucketId, rawUrl: rawUrl);
    if (objectPath == null || objectPath.isEmpty) return rawUrl;
    try {
      final signed = await _client.storage
          .from(bucketId)
          .createSignedUrl(objectPath, 60 * 60);
      return signed.isEmpty ? rawUrl : signed;
    } catch (_) {
      return rawUrl;
    }
  }

  Future<List<DoctorQueueItem>> fetchQueue(String doctorId) async {
    final response = await _client.rpc(
      'get_doctor_queue_overview',
      params: {'p_doctor_id': doctorId},
    );
    final rows = response as List<dynamic>;
    final result = <DoctorQueueItem>[];
    for (final row in rows) {
      final resolvedPatientImage = await _resolveRenderableStorageUrl(
        rawUrl: row['patient_image_url'] as String?,
        bucketId: 'profile-images',
      );
      result.add(
        DoctorQueueItem(
          appointmentId: row['appointment_id'] as String,
          patientId: row['patient_id'] as String,
          patientName: (row['patient_name'] as String?)?.trim().isNotEmpty == true
              ? row['patient_name'] as String
              : 'Patient',
          patientImageUrl: resolvedPatientImage,
          appointmentDate: _asDateTime(row['appointment_date']),
          status: row['status'] as String? ?? 'scheduled',
          notes: row['notes'] as String?,
          hospitalId: row['hospital_id'] as String?,
          specializationName: row['specialization_name'] as String?,
        ),
      );
    }
    return result;
  }

  Stream<List<DoctorQueueItem>> watchQueue(String doctorId) {
    return _client
        .from('appointments')
        .stream(primaryKey: ['id'])
        .eq('doctor_id', doctorId)
        .order('appointment_date')
        .asyncMap((_) => fetchQueue(doctorId));
  }

  Future<void> updateAppointmentStatus({
    required String appointmentId,
    required String doctorId,
    required String status,
  }) async {
    final normalized = status.trim().toLowerCase();
    if (normalized != 'scheduled' &&
        normalized != 'completed' &&
        normalized != 'cancelled') {
      throw PostgrestException(message: 'Invalid appointment status.');
    }

    try {
      // Prefer direct RLS-safe update to avoid enum/text cast drift
      // when RPC definitions are out of sync on remote environments.
      final rows = await _client
          .from('appointments')
          .update({'status': normalized})
          .eq('id', appointmentId)
          .eq('doctor_id', doctorId)
          .select('id');
      if ((rows as List<dynamic>).isNotEmpty) {
        return;
      }
    } catch (_) {
      // Fallback to RPC path for hospital-admin/super-admin cases.
    }

    final updated = await _client.rpc(
      'doctor_update_appointment_status',
      params: {'p_appointment_id': appointmentId, 'p_status': normalized},
    );
    if (updated != true) {
      throw PostgrestException(message: 'Appointment status update was rejected.');
    }
  }

  Future<List<DoctorConversation>> fetchConversations(String doctorId) async {
    final response = await _client.rpc(
      'get_doctor_conversations_overview',
      params: {'p_doctor_id': doctorId},
    );
    return (response as List<dynamic>)
        .map(
          (row) => DoctorConversation(
            id: row['id'] as String,
            appointmentId: row['appointment_id'] as String,
            appointmentDate: _asDateTime(row['appointment_date']),
            appointmentStatus: row['appointment_status'] as String? ?? 'scheduled',
            patientId: row['patient_id'] as String,
            patientName: row['patient_name'] as String? ?? 'Patient',
            lastMessage: row['last_message'] as String?,
            lastMessageAt: row['last_message_at'] == null
                ? null
                : _asDateTime(row['last_message_at']),
            unreadCount: ((row['unread_count'] as num?) ?? 0).toInt(),
          ),
        )
        .toList()
      ..sort(
        (a, b) => (b.lastMessageAt ?? b.appointmentDate).compareTo(
          a.lastMessageAt ?? a.appointmentDate,
        ),
      );
  }

  Future<String> ensureAppointmentConversation({
    required String appointmentId,
    required String actorId,
  }) async {
    final conversationId = await _client.rpc(
      'ensure_appointment_conversation',
      params: {'p_appointment_id': appointmentId, 'p_actor_id': actorId},
    );
    return (conversationId as String?) ?? '';
  }

  Future<List<DoctorMessage>> fetchMessages(String conversationId) async {
    final response = await _client
        .from('messages')
        .select('id, sender_id, message_text, created_at, is_read')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);
    return (response as List<dynamic>)
        .map(
          (row) => DoctorMessage(
            id: row['id'] as String,
            senderId: row['sender_id'] as String,
            messageText: row['message_text'] as String,
            createdAt: _asDateTime(row['created_at']),
            isRead: row['is_read'] as bool? ?? false,
          ),
        )
        .toList();
  }

  Stream<List<DoctorMessage>> watchMessages(String conversationId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map(
                (row) => DoctorMessage(
                  id: row['id'] as String,
                  senderId: row['sender_id'] as String,
                  messageText: row['message_text'] as String,
                  createdAt: _asDateTime(row['created_at']),
                  isRead: row['is_read'] as bool? ?? false,
                ),
              )
              .toList(),
        );
  }

  Future<void> sendMessage({
    required String conversationId,
    required String senderId,
    required String messageText,
  }) async {
    await _client.rpc(
      'send_conversation_message',
      params: {
        'p_conversation_id': conversationId,
        'p_sender_id': senderId,
        'p_message_text': messageText,
      },
    );
  }

  Future<void> markConversationAsRead({
    required String conversationId,
    required String viewerId,
  }) async {
    await _client.rpc(
      'mark_conversation_read',
      params: {'p_conversation_id': conversationId, 'p_viewer_id': viewerId},
    );
  }

  Future<void> addDiagnosis({
    required String doctorId,
    required String patientId,
    required String diagnosis,
    required String notes,
  }) async {
    await _client.from('medical_records').insert({
      'patient_id': patientId,
      'doctor_id': doctorId,
      'diagnosis': diagnosis,
      'notes': notes,
    });
  }

  Future<void> addPrescription({
    required String doctorId,
    required String patientId,
    required String medicationName,
    required String dosage,
    required String duration,
    required String instructions,
  }) async {
    await _client.from('prescriptions').insert({
      'patient_id': patientId,
      'doctor_id': doctorId,
      'medication_name': medicationName,
      'dosage': dosage,
      'duration': duration,
      'instructions': instructions,
    });
  }

  Future<void> addLabTest({
    required String doctorId,
    required String patientId,
    required String testName,
    required String resultValue,
    List<int>? attachmentBytes,
    String? attachmentFileName,
    String? attachmentMimeType,
  }) async {
    final hasAttachment =
        attachmentBytes != null &&
        attachmentBytes.isNotEmpty &&
        (attachmentFileName ?? '').trim().isNotEmpty;

    if (!hasAttachment) {
      await _client.from('lab_tests').insert({
        'patient_id': patientId,
        'doctor_id': doctorId,
        'test_name': testName,
        'result_value': resultValue,
        'test_date': DateTime.now().toIso8601String().split('T').first,
      });
      return;
    }

    final bucket = 'lab-tests-attachments';
    final objectPath =
        '$doctorId/${DateTime.now().millisecondsSinceEpoch}_${_safeFileName(attachmentFileName!)}';

    final inserted = await _client
        .from('lab_tests')
        .insert({
          'patient_id': patientId,
          'doctor_id': doctorId,
          'test_name': testName,
          'result_value': resultValue,
          'test_date': DateTime.now().toIso8601String().split('T').first,
          'storage_bucket': bucket,
          'storage_path': objectPath,
          'file_url': null,
        })
        .select('id')
        .single();

    await _client.storage
        .from(bucket)
        .uploadBinary(
          objectPath,
          Uint8List.fromList(attachmentBytes),
          fileOptions: FileOptions(
            contentType: attachmentMimeType,
            upsert: false,
          ),
        );

    final fileUrl = _client.storage.from(bucket).getPublicUrl(objectPath);
    await _client
        .from('lab_tests')
        .update({'file_url': fileUrl})
        .eq('id', inserted['id'] as String);
  }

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
    final hasAttachment =
        attachmentBytes != null &&
        attachmentBytes.isNotEmpty &&
        (attachmentFileName ?? '').trim().isNotEmpty;

    if (!hasAttachment) {
      await _client.from('scans').insert({
        'patient_id': patientId,
        'doctor_id': doctorId,
        'scan_type': scanType,
        'file_url': fileUrl,
        'notes': notes,
        'scan_date': DateTime.now().toIso8601String().split('T').first,
      });
      return;
    }

    final bucket = 'scan-attachments';
    final objectPath =
        '$doctorId/${DateTime.now().millisecondsSinceEpoch}_${_safeFileName(attachmentFileName!)}';

    final inserted = await _client
        .from('scans')
        .insert({
          'patient_id': patientId,
          'doctor_id': doctorId,
          'scan_type': scanType,
          'file_url': null,
          'notes': notes,
          'scan_date': DateTime.now().toIso8601String().split('T').first,
          'storage_bucket': bucket,
          'storage_path': objectPath,
        })
        .select('id')
        .single();

    await _client.storage
        .from(bucket)
        .uploadBinary(
          objectPath,
          Uint8List.fromList(attachmentBytes),
          fileOptions: FileOptions(
            contentType: attachmentMimeType,
            upsert: false,
          ),
        );

    final uploadedUrl = _client.storage.from(bucket).getPublicUrl(objectPath);
    await _client
        .from('scans')
        .update({'file_url': uploadedUrl})
        .eq('id', inserted['id'] as String);
  }

  Future<DoctorCareHistory> fetchCareHistory({
    required String doctorId,
    required String patientId,
  }) async {
    final diagnosisRows = await _client
        .from('medical_records')
        .select('diagnosis, notes, created_at')
        .eq('doctor_id', doctorId)
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);
    final prescriptionRows = await _client
        .from('prescriptions')
        .select('medication_name, dosage, duration, instructions, created_at')
        .eq('doctor_id', doctorId)
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);
    final labRows = await _client
        .from('lab_tests')
        .select(
          'test_name, result_value, normal_range, unit, file_url, test_date, created_at',
        )
        .eq('doctor_id', doctorId)
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);
    final scanRows = await _client
        .from('scans')
        .select('scan_type, file_url, notes, scan_date, created_at')
        .eq('doctor_id', doctorId)
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);

    return DoctorCareHistory(
      diagnoses: (diagnosisRows as List<dynamic>)
          .map(
            (row) => DoctorDiagnosisHistoryItem(
              diagnosis: (row['diagnosis'] as String?)?.trim().isNotEmpty == true
                  ? row['diagnosis'] as String
                  : 'Diagnosis',
              notes: (row['notes'] as String?) ?? '',
              createdAt: _asDateTime(row['created_at']),
            ),
          )
          .toList(),
      prescriptions: (prescriptionRows as List<dynamic>)
          .map(
            (row) => DoctorPrescriptionHistoryItem(
              medicationName: (row['medication_name'] as String?) ?? 'Medication',
              dosage: (row['dosage'] as String?) ?? '-',
              duration: (row['duration'] as String?) ?? '-',
              instructions: (row['instructions'] as String?) ?? '',
              createdAt: _asDateTime(row['created_at']),
            ),
          )
          .toList(),
      labTests: (labRows as List<dynamic>)
          .map(
            (row) => DoctorLabTestHistoryItem(
              testName: (row['test_name'] as String?) ?? 'Lab test',
              resultValue: (row['result_value'] as String?) ?? '-',
              normalRange: row['normal_range'] as String?,
              unit: row['unit'] as String?,
              fileUrl: row['file_url'] as String?,
              testDate: row['test_date'] == null
                  ? null
                  : _asDateTime(row['test_date']),
              createdAt: _asDateTime(row['created_at']),
            ),
          )
          .toList(),
      scans: (scanRows as List<dynamic>)
          .map(
            (row) => DoctorScanHistoryItem(
              scanType: (row['scan_type'] as String?) ?? 'Scan',
              fileUrl: row['file_url'] as String?,
              notes: (row['notes'] as String?) ?? '',
              scanDate: row['scan_date'] == null
                  ? null
                  : _asDateTime(row['scan_date']),
              createdAt: _asDateTime(row['created_at']),
            ),
          )
          .toList(),
    );
  }
}
