import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/app_bootstrap_provider.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/app_user_profile.dart';
import '../../domain/entities/sign_up_payload.dart';
import '../../domain/entities/specialization_option.dart';
import '../../domain/entities/user_role.dart';
import '../../domain/repositories/auth_repository.dart';

final selectedRoleProvider = StateProvider<UserRole>((ref) => UserRole.patient);

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final storage = ref.watch(appLocalStorageProvider);
  return AuthRemoteDataSource(Supabase.instance.client, storage);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remote = ref.watch(authRemoteDataSourceProvider);
  return AuthRepositoryImpl(remote);
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges();
});

final currentUserProfileProvider = FutureProvider.autoDispose<AppUserProfile?>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  return repo.currentUserProfile();
});

final specializationsProvider = FutureProvider<List<SpecializationOption>>((
  ref,
) async {
  final repo = ref.watch(authRepositoryProvider);
  return repo.fetchSpecializations();
});

class AuthController extends AutoDisposeAsyncNotifier<void> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<void> build() async {}

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.signIn(email: email.trim(), password: password),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Login failed. Please try again.');
    }
    try {
      await _repo.finalizePendingSignupMediaIfNeeded();
    } catch (_) {
      // Non-blocking: login should still proceed even if media finalization fails.
    }
    // Ensure role resolver/dashboard always reads a fresh profile after login.
    ref.invalidate(currentUserProfileProvider);
  }

  Future<void> resetPassword({required String email}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.resetPassword(email: email));
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Password reset failed. Please try again.');
    }
  }

  Future<void> signUp(SignUpPayload payload) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.signUp(payload));
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Signup failed. Please try again.');
    }
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repo.signOut);
    // Clear cached profile so next login starts from a clean auth state.
    ref.invalidate(currentUserProfileProvider);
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
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repo.updateProfile(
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
      ),
    );
    if (state.hasError) {
      throw state.error is AppFailure
          ? state.error as AppFailure
          : const AppFailure('Profile update failed. Please try again.');
    }

    ref.invalidate(currentUserProfileProvider);
  }
}

final authControllerProvider =
    AutoDisposeAsyncNotifierProvider<AuthController, void>(AuthController.new);
