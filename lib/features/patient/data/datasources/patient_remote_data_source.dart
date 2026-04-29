import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/patient_appointment.dart';
import '../../domain/entities/patient_allergy.dart';
import '../../domain/entities/patient_conversation.dart';
import '../../domain/entities/patient_chronic_condition.dart';
import '../../domain/entities/patient_doctor_timeline_card.dart';
import '../../domain/entities/patient_doctor_timeline_entry.dart';
import '../../domain/entities/hospital_catalog_item.dart';
import '../../domain/entities/hospital_doctor_item.dart';
import '../../domain/entities/hospital_specialty_item.dart';
import '../../domain/entities/patient_message.dart';
import '../../domain/entities/specialty_showcase_item.dart';
import '../../domain/entities/patient_timeline_item.dart';

class PatientRemoteDataSource {
  PatientRemoteDataSource(this._client);

  final SupabaseClient _client;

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
    if (uri == null) {
      return null;
    }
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
        if (match) {
          return i + marker.length;
        }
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
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return null;
    }
    final objectPath = _extractObjectPath(bucketId: bucketId, rawUrl: rawUrl);
    if (objectPath == null || objectPath.isEmpty) {
      return rawUrl;
    }
    try {
      final signed = await _client.storage
          .from(bucketId)
          .createSignedUrl(objectPath, 60 * 60);
      if (signed.isEmpty) {
        return rawUrl;
      }
      return signed;
    } catch (_) {
      // Never fail the whole specialty list because one image path is invalid.
      return rawUrl;
    }
  }

  Future<List<PatientAppointment>> fetchAppointments(String patientId) async {
    final response = await _client.rpc(
      'get_patient_appointments_details',
      params: {'p_patient_id': patientId},
    );
    final rows = response as List<dynamic>;
    return rows.map((row) {
      return PatientAppointment(
        id: row['id'] as String,
        doctorId: row['doctor_id'] as String,
        doctorName: (row['doctor_name'] as String?)?.trim().isNotEmpty == true
            ? row['doctor_name'] as String
            : 'Doctor',
        appointmentDate: _asDateTime(row['appointment_date']),
        status: row['status'] as String? ?? 'scheduled',
        notes: row['notes'] as String?,
        hospitalId: row['hospital_id'] as String?,
        specializationName: row['specialization_name'] as String?,
      );
    }).toList();
  }

  Stream<List<PatientAppointment>> watchAppointments(String patientId) {
    return _client
        .from('appointments')
        .stream(primaryKey: ['id'])
        .eq('patient_id', patientId)
        .order('appointment_date')
        .asyncMap((_) => fetchAppointments(patientId));
  }

  Future<List<PatientTimelineItem>> fetchTimeline(String patientId) async {
    final records = await _client
        .from('medical_records')
        .select('id, diagnosis, notes, created_at')
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);
    final prescriptions = await _client
        .from('prescriptions')
        .select(
          'id, medication_name, dosage, duration, instructions, created_at',
        )
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);
    final labTests = await _client
        .from('lab_tests')
        .select(
          'id, test_name, result_value, normal_range, unit, test_date, file_url, storage_bucket, storage_path, created_at',
        )
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);
    final scans = await _client
        .from('scans')
        .select(
          'id, scan_type, notes, scan_date, file_url, storage_bucket, storage_path, created_at',
        )
        .eq('patient_id', patientId)
        .order('created_at', ascending: false)
        .limit(20);

    final items = <PatientTimelineItem>[
      ...((records as List<dynamic>).map(
        (row) => PatientTimelineItem(
          id: row['id'] as String,
          type: TimelineItemType.medicalRecord,
          title: row['diagnosis'] as String? ?? 'Diagnosis Update',
          subtitle: row['notes'] as String? ?? 'Medical note recorded',
          createdAt: _asDateTime(row['created_at']),
          detailLines: [
            'Type: Medical record',
            if ((row['notes'] as String?)?.trim().isNotEmpty == true)
              'Doctor notes: ${row['notes']}',
          ],
        ),
      )),
      ...((prescriptions as List<dynamic>).map(
        (row) => PatientTimelineItem(
          id: row['id'] as String,
          type: TimelineItemType.prescription,
          title: row['medication_name'] as String? ?? 'Prescription',
          subtitle: row['instructions'] as String? ?? 'No instructions',
          createdAt: _asDateTime(row['created_at']),
          detailLines: [
            'Dosage: ${row['dosage'] as String? ?? '-'}',
            'Duration: ${row['duration'] as String? ?? '-'}',
            if ((row['instructions'] as String?)?.trim().isNotEmpty == true)
              'Instructions: ${row['instructions']}',
          ],
        ),
      )),
    ];

    for (final row in (labTests as List<dynamic>)) {
      final bucket =
          (row['storage_bucket'] as String?)?.trim().isNotEmpty == true
          ? row['storage_bucket'] as String
          : 'lab-tests-attachments';
      final rawAttachment =
          (row['storage_path'] as String?) ?? (row['file_url'] as String?);
      final attachmentUrl = await _resolveRenderableStorageUrl(
        rawUrl: rawAttachment,
        bucketId: bucket,
      );
      items.add(
        PatientTimelineItem(
          id: row['id'] as String,
          type: TimelineItemType.labTest,
          title: row['test_name'] as String? ?? 'Lab Test',
          subtitle: row['result_value'] as String? ?? 'Result pending',
          createdAt: _asDateTime(row['created_at']),
          detailLines: [
            'Result: ${row['result_value'] as String? ?? '-'}',
            'Normal range: ${row['normal_range'] as String? ?? '-'}',
            'Unit: ${row['unit'] as String? ?? '-'}',
            'Test date: ${(row['test_date'] as String?) ?? '-'}',
          ],
          attachmentUrl: attachmentUrl,
        ),
      );
    }

    for (final row in (scans as List<dynamic>)) {
      final bucket =
          (row['storage_bucket'] as String?)?.trim().isNotEmpty == true
          ? row['storage_bucket'] as String
          : 'scan-attachments';
      final rawAttachment =
          (row['storage_path'] as String?) ?? (row['file_url'] as String?);
      final attachmentUrl = await _resolveRenderableStorageUrl(
        rawUrl: rawAttachment,
        bucketId: bucket,
      );
      items.add(
        PatientTimelineItem(
          id: row['id'] as String,
          type: TimelineItemType.scan,
          title: row['scan_type'] as String? ?? 'Scan',
          subtitle: row['notes'] as String? ?? 'No notes',
          createdAt: _asDateTime(row['created_at']),
          detailLines: [
            if ((row['notes'] as String?)?.trim().isNotEmpty == true)
              'Notes: ${row['notes']}',
            'Scan date: ${(row['scan_date'] as String?) ?? '-'}',
          ],
          attachmentUrl: attachmentUrl,
        ),
      );
    }

    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<List<PatientDoctorTimelineCard>> fetchTimelineDoctors(
    String patientId,
  ) async {
    final response = await _client.rpc(
      'get_patient_timeline_doctors',
      params: {'p_patient_id': patientId},
    );
    final rows = response as List<dynamic>;
    return rows
        .map(
          (row) => PatientDoctorTimelineCard(
            doctorId: row['doctor_id'] as String,
            doctorName:
                (row['doctor_name'] as String?)?.trim().isNotEmpty == true
                ? row['doctor_name'] as String
                : 'Doctor',
            specializationName:
                (row['specialization_name'] as String?)?.trim().isNotEmpty ==
                    true
                ? row['specialization_name'] as String
                : 'General',
            medicalRecordsCount: ((row['medical_records_count'] as num?) ?? 0)
                .toInt(),
            prescriptionsCount: ((row['prescriptions_count'] as num?) ?? 0)
                .toInt(),
            labTestsCount: ((row['lab_tests_count'] as num?) ?? 0).toInt(),
            scansCount: ((row['scans_count'] as num?) ?? 0).toInt(),
            latestEntryAt: row['latest_entry_at'] == null
                ? null
                : _asDateTime(row['latest_entry_at']),
          ),
        )
        .toList();
  }

  Future<List<PatientDoctorTimelineEntry>> fetchTimelineByDoctor({
    required String patientId,
    required String doctorId,
  }) async {
    final response = await _client.rpc(
      'get_patient_timeline_entries_by_doctor',
      params: {'p_patient_id': patientId, 'p_doctor_id': doctorId},
    );
    final rows = response as List<dynamic>;
    final result = <PatientDoctorTimelineEntry>[];
    for (final row in rows) {
      final rawAttachment = row['attachment_url'] as String?;
      final entryType = row['entry_type'] as String? ?? 'entry';
      final bucketId = entryType == 'lab_test'
          ? 'lab-tests-attachments'
          : 'scan-attachments';
      final resolvedAttachment =
          rawAttachment == null || rawAttachment.trim().isEmpty
          ? null
          : await _resolveRenderableStorageUrl(
              rawUrl: rawAttachment,
              bucketId: bucketId,
            );
      result.add(
        PatientDoctorTimelineEntry(
          entryType: entryType,
          title: row['title'] as String? ?? 'Care entry',
          subtitle: row['subtitle'] as String? ?? '',
          createdAt: _asDateTime(row['created_at']),
          attachmentUrl: resolvedAttachment,
        ),
      );
    }
    return result;
  }

  Future<List<PatientAllergy>> fetchAllergies(String patientId) async {
    final response = await _client
        .from('allergies')
        .select('id, allergen_name, reaction, severity, created_at')
        .eq('patient_id', patientId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map(
          (row) => PatientAllergy(
            id: row['id'] as String,
            allergenName: row['allergen_name'] as String? ?? 'Allergy',
            reaction: row['reaction'] as String?,
            severity: row['severity'] as String?,
            createdAt: _asDateTime(row['created_at']),
          ),
        )
        .toList();
  }

  Future<List<PatientChronicCondition>> fetchChronicConditions(
    String patientId,
  ) async {
    final response = await _client
        .from('chronic_conditions')
        .select('id, condition_name, notes, diagnosed_at, created_at')
        .eq('patient_id', patientId)
        .order('created_at', ascending: false);
    return (response as List<dynamic>)
        .map(
          (row) => PatientChronicCondition(
            id: row['id'] as String,
            conditionName: row['condition_name'] as String? ?? 'Condition',
            notes: row['notes'] as String?,
            diagnosedAt: row['diagnosed_at'] == null
                ? null
                : _asDateTime(row['diagnosed_at']),
            createdAt: _asDateTime(row['created_at']),
          ),
        )
        .toList();
  }

  Future<void> addAllergy({
    required String patientId,
    required String allergenName,
    String? reaction,
    String? severity,
  }) async {
    await _client.from('allergies').insert({
      'patient_id': patientId,
      'allergen_name': allergenName.trim(),
      'reaction': reaction?.trim().isEmpty == true ? null : reaction?.trim(),
      'severity': severity?.trim().isEmpty == true ? null : severity?.trim(),
    });
  }

  Future<void> addChronicCondition({
    required String patientId,
    required String conditionName,
    String? notes,
    DateTime? diagnosedAt,
  }) async {
    await _client.from('chronic_conditions').insert({
      'patient_id': patientId,
      'condition_name': conditionName.trim(),
      'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
      'diagnosed_at': diagnosedAt?.toIso8601String().split('T').first,
    });
  }

  Future<List<PatientConversation>> fetchConversations(String patientId) async {
    final response = await _client.rpc(
      'get_patient_conversations_overview',
      params: {'p_patient_id': patientId},
    );
    return (response as List<dynamic>)
        .map(
          (row) => PatientConversation(
            id: row['id'] as String,
            appointmentId: row['appointment_id'] as String,
            appointmentDate: _asDateTime(row['appointment_date']),
            appointmentStatus:
                row['appointment_status'] as String? ?? 'scheduled',
            doctorId: row['doctor_id'] as String,
            doctorName: row['doctor_name'] as String? ?? 'Doctor',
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

  Future<List<PatientMessage>> fetchMessages(String conversationId) async {
    final response = await _client
        .from('messages')
        .select('id, sender_id, message_text, created_at, is_read')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);
    return (response as List<dynamic>)
        .map(
          (row) => PatientMessage(
            id: row['id'] as String,
            senderId: row['sender_id'] as String,
            messageText: row['message_text'] as String,
            createdAt: _asDateTime(row['created_at']),
            isRead: row['is_read'] as bool? ?? false,
          ),
        )
        .toList();
  }

  Stream<List<PatientMessage>> watchMessages(String conversationId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map(
          (rows) => rows
              .map(
                (row) => PatientMessage(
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

  Future<List<HospitalCatalogItem>> fetchHospitalsCatalog({
    String? search,
    String? specializationId,
  }) async {
    final response = await _client.rpc(
      'get_hospitals_catalog',
      params: {
        'search_text': search,
        'specialization_filter': specializationId,
      },
    );

    return (response as List<dynamic>).map((row) {
      return HospitalCatalogItem(
        hospitalId: row['hospital_id'] as String,
        hospitalName: row['hospital_name'] as String,
        hospitalAddress: row['hospital_address'] as String?,
        hospitalPhone: row['hospital_phone'] as String?,
        specialtiesCount: ((row['specialties_count'] as num?) ?? 0).toInt(),
        doctorsCount: ((row['doctors_count'] as num?) ?? 0).toInt(),
      );
    }).toList();
  }

  Future<List<SpecialtyShowcaseItem>> fetchSpecialtyShowcase() async {
    final response = await _client
        .from('specializations')
        .select('id, name, image_url, active')
        .eq('active', true)
        .order('name', ascending: true);
    final rows = response as List<dynamic>;
    final result = <SpecialtyShowcaseItem>[];
    for (final row in rows) {
      final rawImage = row['image_url'] as String?;
      final renderableImage = await _resolveRenderableStorageUrl(
        rawUrl: rawImage,
        bucketId: 'profile-images',
      );
      result.add(
        SpecialtyShowcaseItem(
          id: row['id'] as String,
          name: row['name'] as String,
          imageUrl: renderableImage,
        ),
      );
    }
    return result;
  }

  Future<List<HospitalSpecialtyItem>> fetchHospitalSpecialties(
    String hospitalId,
  ) async {
    final response = await _client.rpc(
      'get_hospital_specialties',
      params: {'p_hospital_id': hospitalId},
    );
    final rows = response as List<dynamic>;
    final result = <HospitalSpecialtyItem>[];
    for (final row in rows) {
      final rawImage = row['specialization_image_url'] as String?;
      final renderableImage = await _resolveRenderableStorageUrl(
        rawUrl: rawImage,
        bucketId: 'profile-images',
      );
      result.add(
        HospitalSpecialtyItem(
          specializationId: row['specialization_id'] as String,
          specializationName: row['specialization_name'] as String,
          specializationImageUrl: renderableImage,
          doctorsCount: ((row['doctors_count'] as num?) ?? 0).toInt(),
        ),
      );
    }
    return result;
  }

  Future<List<HospitalDoctorItem>> fetchHospitalDoctorsBySpecialty({
    required String hospitalId,
    required String specializationId,
  }) async {
    final response = await _client.rpc(
      'get_hospital_doctors_by_specialty',
      params: {
        'p_hospital_id': hospitalId,
        'p_specialization_id': specializationId,
      },
    );
    final rows = response as List<dynamic>;
    final result = <HospitalDoctorItem>[];
    for (final row in rows) {
      final resolvedDoctorImage = await _resolveRenderableStorageUrl(
        rawUrl: row['doctor_image_url'] as String?,
        bucketId: 'profile-images',
      );
      final resolvedSpecializationImage = await _resolveRenderableStorageUrl(
        rawUrl: row['specialization_image_url'] as String?,
        bucketId: 'profile-images',
      );
      result.add(
        HospitalDoctorItem(
          doctorId: row['doctor_id'] as String,
          doctorName: row['doctor_name'] as String,
          doctorImageUrl: resolvedDoctorImage,
          doctorVerified: row['doctor_verified'] as bool? ?? false,
          specializationId: row['specialization_id'] as String,
          specializationName: row['specialization_name'] as String,
          specializationImageUrl: resolvedSpecializationImage,
        ),
      );
    }
    return result;
  }

  Future<void> createAppointment({
    required String patientId,
    required String doctorId,
    required String hospitalId,
    required DateTime appointmentDate,
    String? notes,
  }) async {
    await _client.from('appointments').insert({
      'patient_id': patientId,
      'doctor_id': doctorId,
      'hospital_id': hospitalId,
      'appointment_date': appointmentDate.toIso8601String(),
      'status': 'scheduled',
      'notes': notes,
    });
  }

  Future<void> deleteAppointment({
    required String appointmentId,
    required String patientId,
  }) async {
    final deleted = await _client
        .from('appointments')
        .delete()
        .eq('id', appointmentId)
        .eq('patient_id', patientId)
        .select('id');
    final deletedRows = deleted as List<dynamic>;
    if (deletedRows.isEmpty) {
      throw const AppFailure(
        'Delete failed. Appointment was not removed due to permissions.',
      );
    }
  }
}
