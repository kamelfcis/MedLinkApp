class AppRoutes {
  const AppRoutes._();

  static const splash = '/';
  static const onboarding = '/onboarding';
  static const roleSelection = '/role-selection';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const signup = '/signup';
  static const emailConfirmed = '/email-confirmed';
  static const roleResolver = '/role-resolver';
  static const patientDashboard = '/patient-dashboard';
  static const doctorDashboard = '/doctor-dashboard';
  static const patientAppointments = '/patient/appointments';
  static const patientHospitals = '/patient/hospitals';
  static const patientHospitalDetails = '/patient/hospitals/:hospitalId';
  static const patientHospitalDoctors =
      '/patient/hospitals/:hospitalId/specialties/:specializationId/doctors';
  static const patientDoctorDetails = '/patient/doctors/:doctorId';
  static const patientTimeline = '/patient/timeline';
  static const patientConversations = '/patient/conversations';
  static const doctorQueue = '/doctor/queue';
  static const doctorConversations = '/doctor/conversations';
  static const settings = '/settings';
  static const profile = '/profile';
  static const privacy = '/settings/privacy';
  static const help = '/settings/help';
  static const about = '/settings/about';
}
