import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../domain/entities/patient_doctor_timeline_card.dart';
import 'patient_health_entries_screen.dart';
import 'patient_doctor_timeline_details_screen.dart';
import '../providers/patient_providers.dart';
import '../widgets/patient_bottom_nav_bar.dart';

class PatientTimelineScreen extends ConsumerWidget {
  const PatientTimelineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncDoctors = ref.watch(patientTimelineDoctorsProvider);

    return GradientScaffold(
      showPremiumBackground: true,
      bottomNavigationBar: const PatientBottomNavBar(currentIndex: 2),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _HealthFab(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const PatientHealthEntriesScreen(),
            ),
          );
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.timelineTab,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => context.push(AppRoutes.settings),
                icon: const Icon(Icons.settings_rounded, color: Colors.white),
                tooltip: l10n.settingsTitle,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Doctors who added care entries',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: asyncDoctors.when(
              loading: () => const AppLoadingIndicator(),
              error: (error, stack) => Center(
                child: Text(
                  '$error',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (doctors) {
                if (doctors.isEmpty) {
                  return const Center(
                    child: Text(
                      'No doctor care data yet.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: doctors.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doctor = doctors[index];
                    return _DoctorTimelineCard(
                      doctor: doctor,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PatientDoctorTimelineDetailsScreen(
                              doctorId: doctor.doctorId,
                              doctorName: doctor.doctorName,
                              specializationName: doctor.specializationName,
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthFab extends StatelessWidget {
  const _HealthFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF2F7BFF), Color(0xFF2ED6FF)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x5534D0FF),
            blurRadius: 24,
            spreadRadius: 2,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
        label: const Text(
          'Add Health Info',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _DoctorTimelineCard extends StatelessWidget {
  const _DoctorTimelineCard({required this.doctor, required this.onTap});

  final PatientDoctorTimelineCard doctor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1F6FFF), Color(0xFF34D0FF)],
                      ),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doctor.doctorName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          doctor.specializationName,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.76),
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white70,
                    size: 16,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _CountChip(
                    icon: Icons.assignment_rounded,
                    label: 'Records',
                    value: doctor.medicalRecordsCount ?? 0,
                  ),
                  _CountChip(
                    icon: Icons.medication_rounded,
                    label: 'Prescriptions',
                    value: doctor.prescriptionsCount ?? 0,
                  ),
                  _CountChip(
                    icon: Icons.biotech_rounded,
                    label: 'Lab Tests',
                    value: doctor.labTestsCount ?? 0,
                  ),
                  _CountChip(
                    icon: Icons.document_scanner_rounded,
                    label: 'Scans',
                    value: doctor.scansCount ?? 0,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
