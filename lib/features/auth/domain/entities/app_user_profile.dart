import 'package:equatable/equatable.dart';

import 'user_role.dart';

class AppUserProfile extends Equatable {
  const AppUserProfile({
    required this.id,
    required this.fullName,
    this.email,
    this.phoneNumber,
    required this.role,
    this.nationalId,
    this.insuranceProvider,
    this.mohLicenseNumber,
    this.specializationId,
    this.mohLicenseUrl,
    this.profileImageUrl,
    this.insuranceCardUrl,
    this.doctorVerified,
  });

  final String id;
  final String fullName;
  final String? email;
  final String? phoneNumber;
  final UserRole role;
  final String? nationalId;
  final String? insuranceProvider;
  final String? mohLicenseNumber;
  final String? specializationId;
  final String? mohLicenseUrl;
  final String? profileImageUrl;
  final String? insuranceCardUrl;
  final bool? doctorVerified;

  @override
  List<Object?> get props => [
    id,
    fullName,
    email,
    phoneNumber,
    role,
    nationalId,
    insuranceProvider,
    mohLicenseNumber,
    specializationId,
    mohLicenseUrl,
    profileImageUrl,
    insuranceCardUrl,
    doctorVerified,
  ];
}
