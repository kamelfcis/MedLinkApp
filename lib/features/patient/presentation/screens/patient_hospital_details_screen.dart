import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../providers/patient_providers.dart';

class PatientHospitalDetailsScreen extends ConsumerWidget {
  const PatientHospitalDetailsScreen({
    required this.hospitalId,
    required this.hospitalName,
    this.hospitalAddress,
    this.hospitalPhone,
    super.key,
  });

  final String hospitalId;
  final String hospitalName;
  final String? hospitalAddress;
  final String? hospitalPhone;

  Future<void> _callHospital(BuildContext context) async {
    final phone = hospitalPhone?.trim();
    if (phone == null || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hospital phone number is not available.')),
      );
      return;
    }
    final dialUri = Uri(scheme: 'tel', path: phone);
    final launched = await launchUrl(dialUri);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not start phone call.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSpecialties = ref.watch(hospitalSpecialtiesProvider(hospitalId));

    return GradientScaffold(
      showPremiumBackground: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hospitalName,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Available Specialities',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.82)),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Row(
              children: [
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.local_hospital_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hospitalAddress?.trim().isNotEmpty == true
                            ? hospitalAddress!
                            : 'Address unavailable',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hospitalPhone?.trim().isNotEmpty == true
                            ? hospitalPhone!
                            : 'No phone available',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Call hospital',
                  onPressed: () => _callHospital(context),
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.greenAccent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.call_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncSpecialties.when(
              loading: () =>
                  const AppLoadingIndicator(label: 'Loading specialities...'),
              error: (error, stack) => Center(
                child: Text(
                  error is Exception ? error.toString() : 'Something went wrong.',
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Center(
                    child: Text(
                      'No specialities available for this hospital.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }
                return GridView.builder(
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _SpecialtyPremiumCard(
                      name: item.specializationName,
                      doctorsCount: item.doctorsCount,
                      imageUrl: item.specializationImageUrl,
                      onTap: () => context.push(
                        '${AppRoutes.patientHospitalDoctors.replaceFirst(':hospitalId', hospitalId).replaceFirst(':specializationId', item.specializationId)}?hospitalName=${Uri.encodeComponent(hospitalName)}&specializationName=${Uri.encodeComponent(item.specializationName)}',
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

class _SpecialtyPremiumCard extends StatelessWidget {
  const _SpecialtyPremiumCard({
    required this.name,
    required this.doctorsCount,
    required this.imageUrl,
    required this.onTap,
  });

  final String name;
  final int doctorsCount;
  final String? imageUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    imageUrl == null
                        ? Container(
                            color: Colors.white12,
                            child: const Icon(
                              Icons.local_hospital_rounded,
                              size: 34,
                              color: Colors.white70,
                            ),
                          )
                        : Image.network(
                            imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, error, stackTrace) => Container(
                              color: Colors.white12,
                              child: const Icon(
                                Icons.image_not_supported_rounded,
                                size: 28,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xAA061733)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.groups_2_rounded, size: 16, color: Colors.white70),
                const SizedBox(width: 6),
                Text(
                  '$doctorsCount doctors',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: Colors.white70,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
