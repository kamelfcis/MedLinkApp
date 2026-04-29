enum UserRole {
  patient,
  doctor;

  String get value => name;

  String get label => this == UserRole.patient ? 'Patient' : 'Doctor';

  static UserRole fromValue(String value) {
    return UserRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => UserRole.patient,
    );
  }
}
