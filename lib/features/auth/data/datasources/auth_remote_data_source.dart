import 'dart:io';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabase_config.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/storage/app_local_storage.dart';
import '../../domain/entities/app_user_profile.dart';
import '../../domain/entities/sign_up_payload.dart';
import '../../domain/entities/specialization_option.dart';
import '../../domain/entities/user_role.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._client, this._localStorage);

  final SupabaseClient _client;
  final AppLocalStorage _localStorage;

  Stream<AuthState> authStateChanges() => _client.auth.onAuthStateChange;

  Future<void> signUp(SignUpPayload payload) async {
    final emailRedirectUri = Uri.parse(SupabaseConfig.emailRedirectTo).replace(
      queryParameters: {
        ...Uri.parse(SupabaseConfig.emailRedirectTo).queryParameters,
        'email': payload.email,
      },
    );

    final response = await _client.auth.signUp(
      email: payload.email,
      password: payload.password,
      emailRedirectTo: emailRedirectUri.toString(),
      data: {
        'full_name': payload.fullName,
        'phone_number': payload.phoneNumber,
        'role': payload.role.value,
        'national_id': payload.nationalId,
        'moh_license_number': payload.mohLicenseNumber,
        'specialization_id': payload.specializationId,
      },
    );

    final user = response.user;
    if (user == null) {
      throw const AppFailure('Unable to create account. Please retry.');
    }

    final hasSession = response.session != null;

    // If signup does not return an authenticated session (common with
    // email confirmation), rely on DB trigger bootstrap and skip direct
    // client inserts that would violate RLS.
    if (!hasSession) {
      await _cachePendingSignupMedia(payload);
      return;
    }

    await _client.from('profiles').upsert({
      'id': user.id,
      'full_name': payload.fullName,
      'phone_number': payload.phoneNumber,
      'role': payload.role.value,
    });

    if (payload.role == UserRole.patient) {
      String? profileImageUrl;
      if (payload.profileImageFileBytes != null &&
          payload.profileImageFileBytes!.isNotEmpty &&
          payload.profileImageFileName != null &&
          payload.profileImageFileName!.isNotEmpty) {
        profileImageUrl = await _uploadFileAndGetUrl(
          bucket: 'profile-images',
          ownerId: user.id,
          fileBytes: payload.profileImageFileBytes!,
          fileName: payload.profileImageFileName!,
          mimeType: payload.profileImageMimeType,
        );
      }

      String? insuranceCardUrl;
      if (payload.insuranceCardFileBytes != null &&
          payload.insuranceCardFileBytes!.isNotEmpty &&
          payload.insuranceCardFileName != null &&
          payload.insuranceCardFileName!.isNotEmpty) {
        insuranceCardUrl = await _uploadFileAndGetUrl(
          bucket: 'patient-insurance-cards',
          ownerId: user.id,
          fileBytes: payload.insuranceCardFileBytes!,
          fileName: payload.insuranceCardFileName!,
          mimeType: payload.insuranceCardMimeType,
        );
      }

      await _client.from('patients').upsert({
        'id': user.id,
        'national_id': payload.nationalId,
        'qr_code': 'ML-${user.id.substring(0, 8).toUpperCase()}',
        'profile_image_url': profileImageUrl,
        'insurance_card_url': insuranceCardUrl,
      });
    } else {
      if (payload.specializationId == null ||
          payload.specializationId!.isEmpty ||
          payload.mohLicenseFileBytes == null ||
          payload.mohLicenseFileBytes!.isEmpty ||
          payload.mohLicenseFileName == null ||
          payload.mohLicenseFileName!.isEmpty) {
        throw const AppFailure(
          'Doctor signup requires specialization and MOH license attachment.',
        );
      }

      final bucket = 'doctor-license-attachments';
      final safeName = _safeFileName(payload.mohLicenseFileName!);
      final objectPath =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}_$safeName';

      await _client.storage
          .from(bucket)
          .uploadBinary(
            objectPath,
            Uint8List.fromList(payload.mohLicenseFileBytes!),
            fileOptions: FileOptions(
              contentType: payload.mohLicenseMimeType,
              upsert: false,
            ),
          );

      final licenseUrl = _client.storage.from(bucket).getPublicUrl(objectPath);
      String? profileImageUrl;
      if (payload.profileImageFileBytes != null &&
          payload.profileImageFileBytes!.isNotEmpty &&
          payload.profileImageFileName != null &&
          payload.profileImageFileName!.isNotEmpty) {
        profileImageUrl = await _uploadFileAndGetUrl(
          bucket: 'profile-images',
          ownerId: user.id,
          fileBytes: payload.profileImageFileBytes!,
          fileName: payload.profileImageFileName!,
          mimeType: payload.profileImageMimeType,
        );
      }

      await _client.from('doctors').upsert({
        'id': user.id,
        'moh_license_number': payload.mohLicenseNumber,
        'specialization_id': payload.specializationId,
        'moh_license_url': licenseUrl,
        'profile_image_url': profileImageUrl,
      });
    }
    await _localStorage.clearPendingSignupMedia();
  }

  String _safeFileName(String fileName) {
    return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  Future<void> _cachePendingSignupMedia(SignUpPayload payload) async {
    if (!_hasPendingSignupMedia(payload)) return;
    await _localStorage.setPendingSignupMedia({
      'email': payload.email.trim().toLowerCase(),
      'role': payload.role.value,
      'profile_image': {
        'path': payload.profileImageFilePath,
        'name': payload.profileImageFileName,
        'mime_type': payload.profileImageMimeType,
      },
      'insurance_card': {
        'path': payload.insuranceCardFilePath,
        'name': payload.insuranceCardFileName,
        'mime_type': payload.insuranceCardMimeType,
      },
      'moh_license': {
        'path': payload.mohLicenseFilePath,
        'name': payload.mohLicenseFileName,
        'mime_type': payload.mohLicenseMimeType,
      },
    });
  }

  bool _hasPendingSignupMedia(SignUpPayload payload) {
    final hasProfile =
        (payload.profileImageFilePath ?? '').trim().isNotEmpty &&
        (payload.profileImageFileName ?? '').trim().isNotEmpty;
    final hasInsurance =
        (payload.insuranceCardFilePath ?? '').trim().isNotEmpty &&
        (payload.insuranceCardFileName ?? '').trim().isNotEmpty;
    final hasMohLicense =
        (payload.mohLicenseFilePath ?? '').trim().isNotEmpty &&
        (payload.mohLicenseFileName ?? '').trim().isNotEmpty;
    return hasProfile || hasInsurance || hasMohLicense;
  }

  Future<void> finalizePendingSignupMediaIfNeeded() async {
    final user = _client.auth.currentUser;
    if (user == null) return;

    final pending = _localStorage.pendingSignupMedia;
    if (pending == null || pending.isEmpty) return;

    final pendingEmail = (pending['email'] as String?)?.trim().toLowerCase();
    final currentEmail = (user.email ?? '').trim().toLowerCase();
    if (pendingEmail == null ||
        pendingEmail.isEmpty ||
        pendingEmail != currentEmail) {
      return;
    }

    final role = UserRole.fromValue((pending['role'] as String?) ?? 'patient');
    final updates = <String, dynamic>{};

    final profileImage = _mapFromDynamic(pending['profile_image']);
    final profileImageUrl = await _uploadFromPending(
      ownerId: user.id,
      bucket: 'profile-images',
      file: profileImage,
    );
    if (profileImageUrl != null) {
      updates['profile_image_url'] = profileImageUrl;
    }

    if (role == UserRole.patient) {
      final insuranceCard = _mapFromDynamic(pending['insurance_card']);
      final insuranceCardUrl = await _uploadFromPending(
        ownerId: user.id,
        bucket: 'patient-insurance-cards',
        file: insuranceCard,
      );
      if (insuranceCardUrl != null) {
        updates['insurance_card_url'] = insuranceCardUrl;
      }
      if (updates.isNotEmpty) {
        await _client.from('patients').update(updates).eq('id', user.id);
      }
    } else {
      final mohLicense = _mapFromDynamic(pending['moh_license']);
      final mohLicenseUrl = await _uploadFromPending(
        ownerId: user.id,
        bucket: 'doctor-license-attachments',
        file: mohLicense,
      );
      if (mohLicenseUrl != null) {
        updates['moh_license_url'] = mohLicenseUrl;
      }
      if (updates.isNotEmpty) {
        await _client.from('doctors').update(updates).eq('id', user.id);
      }
    }

    await _localStorage.clearPendingSignupMedia();
  }

  Future<String?> _uploadFromPending({
    required String ownerId,
    required String bucket,
    required Map<String, dynamic>? file,
  }) async {
    if (file == null || file.isEmpty) return null;
    final path = (file['path'] as String?)?.trim();
    final name = (file['name'] as String?)?.trim();
    if (path == null || path.isEmpty || name == null || name.isEmpty) {
      return null;
    }

    final bytes = await _readFileBytes(path);
    if (bytes == null || bytes.isEmpty) return null;

    return _uploadFileAndGetUrl(
      bucket: bucket,
      ownerId: ownerId,
      fileBytes: bytes,
      fileName: name,
      mimeType: (file['mime_type'] as String?)?.trim(),
    );
  }

  Future<List<int>?> _readFileBytes(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? _mapFromDynamic(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  Future<String> _uploadFileAndGetUrl({
    required String bucket,
    required String ownerId,
    required List<int> fileBytes,
    required String fileName,
    String? mimeType,
  }) async {
    final safeName = _safeFileName(fileName);
    final objectPath =
        '$ownerId/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    await _client.storage
        .from(bucket)
        .uploadBinary(
          objectPath,
          Uint8List.fromList(fileBytes),
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );

    return _client.storage.from(bucket).getPublicUrl(objectPath);
  }

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> resetPassword({required String email}) async {
    await _client.auth.resetPasswordForEmail(email);
  }

  Future<void> signOut() async => _client.auth.signOut();

  Future<List<SpecializationOption>> fetchSpecializations() async {
    final response = await _client
        .from('specializations')
        .select('id, name, image_url')
        .eq('active', true)
        .order('name');
    final rows = response as List<dynamic>;
    final items = <SpecializationOption>[];
    for (final item in rows) {
      final resolvedImage = await _resolveRenderableStorageUrl(
        bucket: 'profile-images',
        rawValue: item['image_url'] as String?,
      );
      items.add(
        SpecializationOption(
          id: item['id'] as String,
          name: item['name'] as String,
          imageUrl: resolvedImage,
        ),
      );
    }
    return items;
  }

  Future<AppUserProfile?> currentUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    await finalizePendingSignupMediaIfNeeded();

    final profileData = await _client
        .from('profiles')
        .select('id, full_name, phone_number, role')
        .eq('id', user.id)
        .maybeSingle();

    if (profileData == null) return null;

    final role = UserRole.fromValue(profileData['role'] as String);
    String? nationalId;
    String? insuranceProvider;
    String? insuranceCardUrl;
    String? mohLicenseNumber;
    String? specializationId;
    String? mohLicenseUrl;
    String? profileImageUrl;
    bool? doctorVerified;

    if (role == UserRole.patient) {
      final patientData = await _client
          .from('patients')
          .select(
            'national_id, insurance_provider, profile_image_url, insurance_card_url',
          )
          .eq('id', user.id)
          .maybeSingle();
      nationalId = patientData?['national_id'] as String?;
      insuranceProvider = patientData?['insurance_provider'] as String?;
      profileImageUrl = await _resolveRenderableStorageUrl(
        bucket: 'profile-images',
        rawValue: patientData?['profile_image_url'] as String?,
      );
      insuranceCardUrl = await _resolveRenderableStorageUrl(
        bucket: 'patient-insurance-cards',
        rawValue: patientData?['insurance_card_url'] as String?,
      );
    } else {
      final doctorData = await _client
          .from('doctors')
          .select(
            'moh_license_number, specialization_id, moh_license_url, profile_image_url, verified',
          )
          .eq('id', user.id)
          .maybeSingle();
      mohLicenseNumber = doctorData?['moh_license_number'] as String?;
      specializationId = doctorData?['specialization_id'] as String?;
      mohLicenseUrl = doctorData?['moh_license_url'] as String?;
      doctorVerified = doctorData?['verified'] as bool?;
      profileImageUrl = await _resolveRenderableStorageUrl(
        bucket: 'profile-images',
        rawValue: doctorData?['profile_image_url'] as String?,
      );
    }

    return AppUserProfile(
      id: profileData['id'] as String,
      fullName: profileData['full_name'] as String,
      email: user.email,
      phoneNumber: profileData['phone_number'] as String?,
      role: role,
      nationalId: nationalId,
      insuranceProvider: insuranceProvider,
      mohLicenseNumber: mohLicenseNumber,
      specializationId: specializationId,
      mohLicenseUrl: mohLicenseUrl,
      profileImageUrl: profileImageUrl,
      insuranceCardUrl: insuranceCardUrl,
      doctorVerified: doctorVerified,
    );
  }

  Future<String?> _resolveRenderableStorageUrl({
    required String bucket,
    required String? rawValue,
  }) async {
    final raw = (rawValue ?? '').trim();
    if (raw.isEmpty) return null;

    final objectPath = _extractObjectPath(bucket: bucket, rawValue: raw);
    if (objectPath == null || objectPath.isEmpty) {
      return raw;
    }

    try {
      return await _client.storage
          .from(bucket)
          .createSignedUrl(objectPath, 60 * 60 * 24 * 7);
    } catch (_) {
      return raw;
    }
  }

  String? _extractObjectPath({
    required String bucket,
    required String rawValue,
  }) {
    final raw = rawValue.trim();
    if (raw.isEmpty) return null;

    // Already an object path (e.g. owner/file.jpg).
    if (!raw.startsWith('http://') && !raw.startsWith('https://')) {
      if (raw.startsWith('$bucket/')) {
        return raw.substring(bucket.length + 1);
      }
      return raw;
    }

    final uri = Uri.tryParse(raw);
    if (uri == null) return null;

    final segments = uri.pathSegments;
    final publicMarker = ['storage', 'v1', 'object', 'public', bucket];
    final signMarker = ['storage', 'v1', 'object', 'sign', bucket];

    int indexOfMarker(List<String> marker) {
      for (var i = 0; i <= segments.length - marker.length; i++) {
        var matched = true;
        for (var j = 0; j < marker.length; j++) {
          if (segments[i + j] != marker[j]) {
            matched = false;
            break;
          }
        }
        if (matched) return i + marker.length;
      }
      return -1;
    }

    final fromPublic = indexOfMarker(publicMarker);
    if (fromPublic >= 0 && fromPublic < segments.length) {
      return segments.sublist(fromPublic).join('/');
    }

    final fromSign = indexOfMarker(signMarker);
    if (fromSign >= 0 && fromSign < segments.length) {
      return segments.sublist(fromSign).join('/');
    }

    final bucketIndex = segments.indexOf(bucket);
    if (bucketIndex >= 0 && bucketIndex + 1 < segments.length) {
      return segments.sublist(bucketIndex + 1).join('/');
    }

    return null;
  }

  Future<void> updateProfile({
    required String fullName,
    String? phoneNumber,
    String? nationalId,
    String? insuranceProvider,
    String? mohLicenseNumber,
    String? specializationId,
    List<int>? mohLicenseFileBytes,
    String? mohLicenseFileName,
    String? mohLicenseMimeType,
    List<int>? profileImageBytes,
    String? profileImageFileName,
    String? profileImageMimeType,
    List<int>? insuranceCardFileBytes,
    String? insuranceCardFileName,
    String? insuranceCardMimeType,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AppFailure('Session expired. Please log in again.');
    }

    await _client
        .from('profiles')
        .update({'full_name': fullName, 'phone_number': phoneNumber})
        .eq('id', user.id);

    final role = await _client
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();
    final userRole = UserRole.fromValue(role['role'] as String);

    if (userRole == UserRole.patient) {
      String? uploadedProfileImageUrl;
      if (profileImageBytes != null &&
          profileImageBytes.isNotEmpty &&
          profileImageFileName != null &&
          profileImageFileName.isNotEmpty) {
        uploadedProfileImageUrl = await _uploadFileAndGetUrl(
          bucket: 'profile-images',
          ownerId: user.id,
          fileBytes: profileImageBytes,
          fileName: profileImageFileName,
          mimeType: profileImageMimeType,
        );
      }

      String? uploadedInsuranceCardUrl;
      if (insuranceCardFileBytes != null &&
          insuranceCardFileBytes.isNotEmpty &&
          insuranceCardFileName != null &&
          insuranceCardFileName.isNotEmpty) {
        uploadedInsuranceCardUrl = await _uploadFileAndGetUrl(
          bucket: 'patient-insurance-cards',
          ownerId: user.id,
          fileBytes: insuranceCardFileBytes,
          fileName: insuranceCardFileName,
          mimeType: insuranceCardMimeType,
        );
      }

      await _client
          .from('patients')
          .update({
            'national_id': nationalId,
            'insurance_provider': insuranceProvider,
            ...?(uploadedProfileImageUrl == null
                ? null
                : {'profile_image_url': uploadedProfileImageUrl}),
            ...?(uploadedInsuranceCardUrl == null
                ? null
                : {'insurance_card_url': uploadedInsuranceCardUrl}),
          })
          .eq('id', user.id);
    } else {
      String? uploadedProfileImageUrl;
      if (profileImageBytes != null &&
          profileImageBytes.isNotEmpty &&
          profileImageFileName != null &&
          profileImageFileName.isNotEmpty) {
        uploadedProfileImageUrl = await _uploadFileAndGetUrl(
          bucket: 'profile-images',
          ownerId: user.id,
          fileBytes: profileImageBytes,
          fileName: profileImageFileName,
          mimeType: profileImageMimeType,
        );
      }

      String? uploadedLicenseUrl;
      if (mohLicenseFileBytes != null &&
          mohLicenseFileBytes.isNotEmpty &&
          mohLicenseFileName != null &&
          mohLicenseFileName.isNotEmpty) {
        final bucket = 'doctor-license-attachments';
        final safeName = _safeFileName(mohLicenseFileName);
        final objectPath =
            '${user.id}/${DateTime.now().millisecondsSinceEpoch}_$safeName';
        await _client.storage
            .from(bucket)
            .uploadBinary(
              objectPath,
              Uint8List.fromList(mohLicenseFileBytes),
              fileOptions: FileOptions(
                contentType: mohLicenseMimeType,
                upsert: false,
              ),
            );
        uploadedLicenseUrl = _client.storage
            .from(bucket)
            .getPublicUrl(objectPath);
      }

      await _client
          .from('doctors')
          .update({
            'moh_license_number': mohLicenseNumber,
            'specialization_id': specializationId,
            ...?(uploadedLicenseUrl == null
                ? null
                : {'moh_license_url': uploadedLicenseUrl}),
            ...?(uploadedProfileImageUrl == null
                ? null
                : {'profile_image_url': uploadedProfileImageUrl}),
          })
          .eq('id', user.id);
    }
  }
}
