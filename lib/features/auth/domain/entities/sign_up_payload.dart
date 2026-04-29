import 'user_role.dart';

class SignUpPayload {
  const SignUpPayload({
    required this.fullName,
    required this.email,
    required this.password,
    required this.phoneNumber,
    required this.role,
    this.nationalId,
    this.mohLicenseNumber,
    this.specializationId,
    this.mohLicenseFileBytes,
    this.mohLicenseFileName,
    this.mohLicenseMimeType,
    this.mohLicenseFilePath,
    this.profileImageFileBytes,
    this.profileImageFileName,
    this.profileImageMimeType,
    this.profileImageFilePath,
    this.insuranceCardFileBytes,
    this.insuranceCardFileName,
    this.insuranceCardMimeType,
    this.insuranceCardFilePath,
  });

  final String fullName;
  final String email;
  final String password;
  final String phoneNumber;
  final UserRole role;
  final String? nationalId;
  final String? mohLicenseNumber;
  final String? specializationId;
  final List<int>? mohLicenseFileBytes;
  final String? mohLicenseFileName;
  final String? mohLicenseMimeType;
  final String? mohLicenseFilePath;
  final List<int>? profileImageFileBytes;
  final String? profileImageFileName;
  final String? profileImageMimeType;
  final String? profileImageFilePath;
  final List<int>? insuranceCardFileBytes;
  final String? insuranceCardFileName;
  final String? insuranceCardMimeType;
  final String? insuranceCardFilePath;
}
