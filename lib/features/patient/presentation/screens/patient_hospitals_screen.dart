import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../providers/patient_providers.dart';
import '../widgets/patient_bottom_nav_bar.dart';

class PatientHospitalsScreen extends ConsumerStatefulWidget {
  const PatientHospitalsScreen({super.key});

  @override
  ConsumerState<PatientHospitalsScreen> createState() =>
      _PatientHospitalsScreenState();
}

class _PatientHospitalsScreenState
    extends ConsumerState<PatientHospitalsScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncHospitals = ref.watch(patientHospitalsCatalogProvider);
    final selectedSpecializationName = ref.watch(
      patientHospitalSpecializationNameProvider,
    );

    return GradientScaffold(
      showPremiumBackground: true,
      bottomNavigationBar: const PatientBottomNavBar(currentIndex: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Browse Hospitals',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => context.push(AppRoutes.settings),
                icon: const Icon(Icons.settings_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onSubmitted: (value) {
              ref.read(patientHospitalSearchProvider.notifier).state = value;
            },
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search by hospital name',
              hintStyle: const TextStyle(color: Colors.white60),
              suffixIcon: IconButton(
                icon: const Icon(Icons.search_rounded, color: Colors.white70),
                onPressed: () {
                  ref.read(patientHospitalSearchProvider.notifier).state =
                      _searchController.text;
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (selectedSpecializationName != null &&
              selectedSpecializationName.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                child: Row(
                  children: [
                    const Icon(Icons.filter_alt_rounded, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Filtered by: $selectedSpecializationName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref
                                .read(
                                  patientHospitalSpecializationFilterProvider
                                      .notifier,
                                )
                                .state =
                            null;
                        ref
                                .read(
                                  patientHospitalSpecializationNameProvider
                                      .notifier,
                                )
                                .state =
                            null;
                      },
                      child: const Text(
                        'Clear',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: asyncHospitals.when(
              loading: () =>
                  const AppLoadingIndicator(label: 'Loading hospitals...'),
              error: (error, stack) => Center(
                child: Text(
                  '$error',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (hospitals) {
                if (hospitals.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hospitals available right now.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: hospitals.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final hospital = hospitals[index];
                    return GlassCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.local_hospital_rounded,
                          color: Colors.white,
                        ),
                        title: Text(
                          hospital.hospitalName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        subtitle: Text(
                          '${hospital.specialtiesCount} specialities • ${hospital.doctorsCount} doctors',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white70,
                        ),
                        onTap: () => context.push(
                          '${AppRoutes.patientHospitalDetails.replaceFirst(':hospitalId', hospital.hospitalId)}?name=${Uri.encodeComponent(hospital.hospitalName)}&address=${Uri.encodeComponent(hospital.hospitalAddress ?? '')}&phone=${Uri.encodeComponent(hospital.hospitalPhone ?? '')}',
                        ),
                      ),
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
