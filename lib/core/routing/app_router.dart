import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/domain/entities/user_role.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/email_confirmed_screen.dart';
import '../../features/auth/presentation/screens/role_resolver_screen.dart';
import '../../features/auth/presentation/screens/role_selection_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/dashboard/presentation/screens/doctor_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/patient_dashboard_screen.dart';
import '../../features/doctor/presentation/screens/doctor_conversations_screen.dart';
import '../../features/doctor/presentation/screens/doctor_queue_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../features/patient/presentation/screens/patient_appointments_screen.dart';
import '../../features/patient/presentation/screens/patient_conversations_screen.dart';
import '../../features/patient/presentation/screens/patient_hospital_details_screen.dart';
import '../../features/patient/presentation/screens/patient_hospital_doctor_details_screen.dart';
import '../../features/patient/presentation/screens/patient_hospital_doctors_screen.dart';
import '../../features/patient/presentation/screens/patient_hospitals_screen.dart';
import '../../features/patient/presentation/screens/patient_timeline_screen.dart';
import '../../features/settings/presentation/screens/profile_screen.dart';
import '../../features/settings/presentation/screens/settings_about_screen.dart';
import '../../features/settings/presentation/screens/settings_help_screen.dart';
import '../../features/settings/presentation/screens/settings_privacy_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../providers/app_bootstrap_provider.dart';
import 'app_routes.dart';
import 'go_router_refresh_stream.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = GoRouterRefreshStream(
    ref.watch(authRepositoryProvider).authStateChanges(),
  );

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.roleSelection,
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) =>
            LoginScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.emailConfirmed,
        builder: (context, state) =>
            EmailConfirmedScreen(email: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) {
          final roleValue = state.uri.queryParameters['role'];
          final role = roleValue == null
              ? ref.read(selectedRoleProvider)
              : UserRole.fromValue(roleValue);
          return SignupScreen(initialRole: role);
        },
      ),
      GoRoute(
        path: AppRoutes.roleResolver,
        builder: (context, state) => const RoleResolverScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientDashboard,
        builder: (context, state) => const PatientDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.doctorDashboard,
        builder: (context, state) => const DoctorDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientAppointments,
        builder: (context, state) => const PatientAppointmentsScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientHospitals,
        builder: (context, state) => const PatientHospitalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientHospitalDetails,
        builder: (context, state) => PatientHospitalDetailsScreen(
          hospitalId: state.pathParameters['hospitalId']!,
          hospitalName: state.uri.queryParameters['name'] ?? 'Hospital',
          hospitalAddress: state.uri.queryParameters['address'],
          hospitalPhone: state.uri.queryParameters['phone'],
        ),
      ),
      GoRoute(
        path: AppRoutes.patientHospitalDoctors,
        builder: (context, state) => PatientHospitalDoctorsScreen(
          hospitalId: state.pathParameters['hospitalId']!,
          specializationId: state.pathParameters['specializationId']!,
          hospitalName: state.uri.queryParameters['hospitalName'] ?? 'Hospital',
          specializationName:
              state.uri.queryParameters['specializationName'] ?? 'Specialty',
        ),
      ),
      GoRoute(
        path: AppRoutes.patientDoctorDetails,
        builder: (context, state) => PatientHospitalDoctorDetailsScreen(
          doctorId: state.pathParameters['doctorId']!,
          hospitalId: state.uri.queryParameters['hospitalId'] ?? '',
          hospitalName: state.uri.queryParameters['hospitalName'] ?? 'Hospital',
          specializationName:
              state.uri.queryParameters['specializationName'] ?? 'Specialty',
          doctorName: state.uri.queryParameters['doctorName'] ?? 'Doctor',
          doctorImageUrl: state.uri.queryParameters['doctorImageUrl'],
          doctorVerified:
              state.uri.queryParameters['doctorVerified']?.toLowerCase() ==
              'true',
        ),
      ),
      GoRoute(
        path: AppRoutes.patientTimeline,
        builder: (context, state) => const PatientTimelineScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientConversations,
        builder: (context, state) => const PatientConversationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.doctorQueue,
        builder: (context, state) => const DoctorQueueScreen(),
      ),
      GoRoute(
        path: AppRoutes.doctorConversations,
        builder: (context, state) => const DoctorConversationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacy,
        builder: (context, state) => const SettingsPrivacyScreen(),
      ),
      GoRoute(
        path: AppRoutes.help,
        builder: (context, state) => const SettingsHelpScreen(),
      ),
      GoRoute(
        path: AppRoutes.about,
        builder: (context, state) => const SettingsAboutScreen(),
      ),
    ],
    redirect: (context, state) {
      final isOnboardingDone = ref.read(onboardingCompletedProvider);
      final session = Supabase.instance.client.auth.currentSession;
      final location = state.matchedLocation;

      if (!isOnboardingDone &&
          location != AppRoutes.splash &&
          location != AppRoutes.onboarding &&
          location != AppRoutes.emailConfirmed) {
        return AppRoutes.onboarding;
      }

      final protectedRoutes = <String>{
        AppRoutes.patientDashboard,
        AppRoutes.doctorDashboard,
        AppRoutes.roleResolver,
        AppRoutes.patientAppointments,
        AppRoutes.patientHospitals,
        AppRoutes.patientHospitalDetails,
        AppRoutes.patientHospitalDoctors,
        AppRoutes.patientDoctorDetails,
        AppRoutes.patientTimeline,
        AppRoutes.patientConversations,
        AppRoutes.doctorQueue,
        AppRoutes.doctorConversations,
        AppRoutes.settings,
        AppRoutes.profile,
        AppRoutes.privacy,
        AppRoutes.help,
        AppRoutes.about,
      };
      final guestOnlyRoutes = <String>{
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.forgotPassword,
      };

      if (session == null && protectedRoutes.contains(location)) {
        return AppRoutes.login;
      }

      if (session != null && guestOnlyRoutes.contains(location)) {
        return AppRoutes.roleResolver;
      }

      return null;
    },
  );
});
