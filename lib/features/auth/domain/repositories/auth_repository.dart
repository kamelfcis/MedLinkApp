import 'package:supabase_flutter/supabase_flutter.dart';

import '../entities/app_user_profile.dart';
import '../entities/sign_up_payload.dart';
import '../entities/specialization_option.dart';

abstract class AuthRepository {
  Stream<AuthState> authStateChanges();

  Future<void> signUp(SignUpPayload payload);

  Future<void> signIn({required String email, required String password});

  Future<void> resetPassword({required String email});

  Future<void> signOut();

  Future<void> finalizePendingSignupMediaIfNeeded();

  Future<List<SpecializationOption>> fetchSpecializations();

  Future<AppUserProfile?> currentUserProfile();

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
  });
}
