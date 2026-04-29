import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/medlink_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../doctor/presentation/widgets/doctor_bottom_nav_bar.dart';

class DoctorDashboardScreen extends ConsumerWidget {
  const DoctorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final name = profile?.fullName ?? 'Doctor';
    final isVerified = profile?.doctorVerified ?? false;
    final verificationLabel = isVerified
        ? 'Verification Status: Verified'
        : 'Verification Status: Pending review';
    final verificationColor = isVerified
        ? const Color(0xFF7EF2C4)
        : const Color(0xFFFFD67A);
    final verificationIcon = isVerified
        ? Icons.verified_rounded
        : Icons.verified_user_rounded;

    return GradientScaffold(
      bottomNavigationBar: const DoctorBottomNavBar(currentIndex: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.welcomeDoctor(name),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            child: Row(
              children: [
                Icon(verificationIcon, color: verificationColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    verificationLabel,
                    style: TextStyle(
                      color: verificationColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.groups_rounded,
                    color: Colors.white,
                  ),
                  title: const Text(
                    'Patient Queue',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text(
                    'Upcoming appointments and care-entry workflow',
                    style: TextStyle(color: Colors.white70),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white70,
                  ),
                  onTap: () => context.go(AppRoutes.doctorQueue),
                ),
                const Divider(color: Colors.white24),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.chat_rounded, color: Colors.white),
                  title: const Text(
                    'Conversations',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text(
                    'Patient communication center',
                    style: TextStyle(color: Colors.white70),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white70,
                  ),
                  onTap: () => context.go(AppRoutes.doctorConversations),
                ),
              ],
            ),
          ),
          const Spacer(),
          MedLinkButton(
            label: 'Open Patient Queue',
            icon: Icons.medical_services_rounded,
            onPressed: () => context.go(AppRoutes.doctorQueue),
          ),
          const SizedBox(height: 10),
          GlassCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.settings_rounded, color: Colors.white),
              title: Text(
                l10n.doctorSettingsTileTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                l10n.doctorSettingsTileSubtitle,
                style: const TextStyle(color: Colors.white70),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.white70,
              ),
              onTap: () => context.push(AppRoutes.settings),
            ),
          ),
        ],
      ),
    );
  }
}
