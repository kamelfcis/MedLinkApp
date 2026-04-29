import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/animated_medical_background.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_button.dart';
import '../../domain/entities/user_role.dart';
import '../providers/auth_providers.dart';

class RoleSelectionScreen extends ConsumerWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(selectedRoleProvider);

    Widget roleTile(UserRole value, String lottieAsset) {
      final isSelected = role == value;
      return Expanded(
        child: GestureDetector(
          onTap: () => ref.read(selectedRoleProvider.notifier).state = value,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.all(6),
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 78,
                  child: Lottie.asset(
                    lottieAsset,
                    fit: BoxFit.contain,
                    repeat: isSelected,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return GradientScaffold(
      showPremiumBackground: true,
      backgroundIntensity: MedicalBackgroundIntensity.medium,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
                width: 138,
                height: 138,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.35),
                      Colors.white.withValues(alpha: 0.08),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyanAccent.withValues(alpha: 0.24),
                      blurRadius: 28,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(18),
                child: Image.asset(AppAssets.logo, fit: BoxFit.contain),
              )
              .animate(onPlay: (controller) => controller.repeat(reverse: true))
              .fadeIn(duration: 350.ms)
              .scale(
                duration: 2200.ms,
                begin: const Offset(0.96, 0.96),
                end: const Offset(1.04, 1.04),
                curve: Curves.easeInOutCubic,
              )
              .shimmer(
                duration: 1600.ms,
                color: Colors.cyanAccent.withValues(alpha: 0.22),
              ),
          const SizedBox(height: 14),
          Text(
            'Choose your role',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ).animate(delay: 100.ms).fadeIn(duration: 300.ms).slideY(begin: 0.18),
          const SizedBox(height: 8),
          Text(
            'MedLink personalizes your secure experience.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
          ).animate(delay: 160.ms).fadeIn(duration: 300.ms),
          const SizedBox(height: 26),
          GlassCard(
            child: Row(
              children: [
                roleTile(UserRole.patient, AppAssets.lottiePatientRole),
                roleTile(UserRole.doctor, AppAssets.lottieDoctorRole),
              ],
            ),
          ).animate(delay: 220.ms).fadeIn(duration: 320.ms).scale(),
          const SizedBox(height: 20),
          MedLinkButton(
            label: 'Create Account',
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () async {
              final hasSession =
                  Supabase.instance.client.auth.currentSession != null;
              if (hasSession) {
                await Supabase.instance.client.auth.signOut();
              }
              if (!context.mounted) return;
              context.go('${AppRoutes.signup}?role=${role.value}');
            },
          ).animate(delay: 300.ms).fadeIn(duration: 320.ms),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () =>
                context.go('${AppRoutes.login}?role=${role.value}'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text('I already have an account'),
          ).animate(delay: 360.ms).fadeIn(duration: 300.ms),
        ],
      ),
    );
  }
}
