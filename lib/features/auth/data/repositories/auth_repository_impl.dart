import '../../../../core/errors/error_mapper.dart';
import '../../domain/entities/app_user_profile.dart';
import '../../domain/entities/sign_up_payload.dart';
import '../../domain/entities/specialization_option.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remoteDataSource);

  final AuthRemoteDataSource _remoteDataSource;

  @override
  Stream<AuthState> authStateChanges() => _remoteDataSource.authStateChanges();

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _remoteDataSource.signIn(email: email, password: password);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> resetPassword({required String email}) async {
    try {
      await _remoteDataSource.resetPassword(email: email);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _remoteDataSource.signOut();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> finalizePendingSignupMediaIfNeeded() async {
    try {
      await _remoteDataSource.finalizePendingSignupMediaIfNeeded();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<List<SpecializationOption>> fetchSpecializations() async {
    try {
      return await _remoteDataSource.fetchSpecializations();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> signUp(SignUpPayload payload) async {
    try {
      await _remoteDataSource.signUp(payload);
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<AppUserProfile?> currentUserProfile() async {
    try {
      return await _remoteDataSource.currentUserProfile();
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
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
    try {
      await _remoteDataSource.updateProfile(
        fullName: fullName,
        phoneNumber: phoneNumber,
        nationalId: nationalId,
        insuranceProvider: insuranceProvider,
        mohLicenseNumber: mohLicenseNumber,
        specializationId: specializationId,
        mohLicenseFileBytes: mohLicenseFileBytes,
        mohLicenseFileName: mohLicenseFileName,
        mohLicenseMimeType: mohLicenseMimeType,
        profileImageBytes: profileImageBytes,
        profileImageFileName: profileImageFileName,
        profileImageMimeType: profileImageMimeType,
        insuranceCardFileBytes: insuranceCardFileBytes,
        insuranceCardFileName: insuranceCardFileName,
        insuranceCardMimeType: insuranceCardMimeType,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }
}
