import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../domain/entities/user_role.dart';
import '../providers/auth_providers.dart';

class RoleResolverScreen extends ConsumerWidget {
  const RoleResolverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void safeRedirect(String route) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(route);
      });
    }

    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      safeRedirect(AppRoutes.login);
      return const Scaffold(body: AppLoadingIndicator(label: 'Redirecting...'));
    }

    final profileAsync = ref.watch(currentUserProfileProvider);
    return profileAsync.when(
      loading: () => const Scaffold(
        body: AppLoadingIndicator(label: 'Loading your profile...'),
      ),
      error: (error, stackTrace) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load profile'),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () => ref.invalidate(currentUserProfileProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (profile) {
        if (profile == null) {
          safeRedirect(AppRoutes.roleSelection);
          return const Scaffold(
            body: AppLoadingIndicator(label: 'Preparing your account...'),
          );
        }

        safeRedirect(
          profile.role == UserRole.patient
              ? AppRoutes.patientDashboard
              : AppRoutes.doctorDashboard,
        );
        return const Scaffold(
          body: AppLoadingIndicator(label: 'Entering dashboard...'),
        );
      },
    );
  }
}
