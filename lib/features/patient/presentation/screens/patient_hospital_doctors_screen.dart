import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../providers/patient_providers.dart';

class PatientHospitalDoctorsScreen extends ConsumerStatefulWidget {
  const PatientHospitalDoctorsScreen({
    required this.hospitalId,
    required this.specializationId,
    required this.hospitalName,
    required this.specializationName,
    super.key,
  });

  final String hospitalId;
  final String specializationId;
  final String hospitalName;
  final String specializationName;

  @override
  ConsumerState<PatientHospitalDoctorsScreen> createState() =>
      _PatientHospitalDoctorsScreenState();
}

class _PatientHospitalDoctorsScreenState
    extends ConsumerState<PatientHospitalDoctorsScreen> {
  @override
  Widget build(BuildContext context) {
    final asyncDoctors = ref.watch(
      hospitalDoctorsBySpecialtyProvider((
        hospitalId: widget.hospitalId,
        specializationId: widget.specializationId,
      )),
    );

    return GradientScaffold(
      showPremiumBackground: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.hospitalName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.specializationName,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.82)),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncDoctors.when(
              loading: () =>
                  const AppLoadingIndicator(label: 'Loading doctors...'),
              error: (error, stack) => Center(
                child: Text(
                  '$error',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const Center(
                    child: Text(
                      'No doctors found for this speciality.',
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
                    childAspectRatio: 0.72,
                  ),
                  itemBuilder: (context, index) {
                    final doctor = items[index];
                    return _DoctorPremiumCard(
                      doctorId: doctor.doctorId,
                      doctorName: doctor.doctorName,
                      doctorImageUrl: doctor.doctorImageUrl,
                      verified: doctor.doctorVerified,
                      specializationName: doctor.specializationName,
                      onTap: () {
                        final path = AppRoutes.patientDoctorDetails.replaceFirst(
                          ':doctorId',
                          doctor.doctorId,
                        );
                        context.push(
                          '$path?hospitalId=${Uri.encodeComponent(widget.hospitalId)}&hospitalName=${Uri.encodeComponent(widget.hospitalName)}&specializationName=${Uri.encodeComponent(widget.specializationName)}&doctorName=${Uri.encodeComponent(doctor.doctorName)}&doctorImageUrl=${Uri.encodeComponent(doctor.doctorImageUrl ?? '')}&doctorVerified=${doctor.doctorVerified}',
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

class _DoctorPremiumCard extends StatelessWidget {
  const _DoctorPremiumCard({
    required this.doctorId,
    required this.doctorName,
    required this.doctorImageUrl,
    required this.verified,
    required this.specializationName,
    required this.onTap,
  });

  final String doctorId;
  final String doctorName;
  final String? doctorImageUrl;
  final bool verified;
  final String specializationName;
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
                    doctorImageUrl == null || doctorImageUrl!.trim().isEmpty
                        ? Container(
                            color: Colors.white12,
                            child: const Icon(
                              Icons.person_rounded,
                              size: 42,
                              color: Colors.white70,
                            ),
                          )
                        : Hero(
                            tag: 'doctor-image-$doctorId',
                            child: _PremiumNetworkImage(
                              imageUrl: doctorImageUrl!,
                              fit: BoxFit.cover,
                              fallbackIconSize: 30,
                            ),
                          ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xB00B1F45)],
                        ),
                      ),
                    ),
                    if (verified)
                      const Positioned(
                        top: 8,
                        right: 8,
                        child: Icon(
                          Icons.verified_rounded,
                          color: Colors.greenAccent,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              doctorName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Text(
              specializationName,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            const Row(
              children: [
                Spacer(),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white70,
                  size: 14,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumNetworkImage extends StatelessWidget {
  const _PremiumNetworkImage({
    required this.imageUrl,
    required this.fit,
    required this.fallbackIconSize,
  });

  final String imageUrl;
  final BoxFit fit;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      imageUrl,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) {
          return child;
        }
        return _ShimmerImagePlaceholder(fallbackIconSize: fallbackIconSize);
      },
      errorBuilder: (_, error, stackTrace) => Container(
        color: Colors.white12,
        child: Icon(
          Icons.image_not_supported_rounded,
          size: fallbackIconSize,
          color: Colors.white70,
        ),
      ),
    );
  }
}

class _ShimmerImagePlaceholder extends StatelessWidget {
  const _ShimmerImagePlaceholder({required this.fallbackIconSize});

  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: Colors.white10),
        Align(
          alignment: Alignment.center,
          child: Icon(
            Icons.person_rounded,
            size: fallbackIconSize + 10,
            color: Colors.white38,
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.2, -0.2),
              end: Alignment(1.2, 0.2),
              colors: [
                Colors.transparent,
                Color(0x44FFFFFF),
                Colors.transparent,
              ],
            ),
          ),
        ).animate(onPlay: (controller) => controller.repeat()).fadeIn(
          duration: 450.ms,
        ),
      ],
    );
  }
}
