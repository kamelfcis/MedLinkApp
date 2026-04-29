import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../providers/patient_providers.dart';

class PatientHospitalDoctorDetailsScreen extends ConsumerStatefulWidget {
  const PatientHospitalDoctorDetailsScreen({
    required this.doctorId,
    required this.hospitalId,
    required this.hospitalName,
    required this.specializationName,
    required this.doctorName,
    required this.doctorImageUrl,
    required this.doctorVerified,
    super.key,
  });

  final String doctorId;
  final String hospitalId;
  final String hospitalName;
  final String specializationName;
  final String doctorName;
  final String? doctorImageUrl;
  final bool doctorVerified;

  @override
  ConsumerState<PatientHospitalDoctorDetailsScreen> createState() =>
      _PatientHospitalDoctorDetailsScreenState();
}

class _PatientHospitalDoctorDetailsScreenState
    extends ConsumerState<PatientHospitalDoctorDetailsScreen> {
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _bookAppointment() async {
    final patientId = ref.read(currentPatientIdProvider);
    if (patientId == null) {
      return;
    }

    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (time == null || !mounted) return;

    final appointmentDate = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(patientAppointmentBookingControllerProvider.notifier)
          .book(
            patientId: patientId,
            doctorId: widget.doctorId,
            hospitalId: widget.hospitalId,
            appointmentDate: appointmentDate,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );
      if (!mounted) return;
      _notesController.clear();
      AwesomeDialog(
        context: context,
        dialogType: DialogType.success,
        animType: AnimType.scale,
        title: 'Appointment Confirmed',
        desc:
            'Your appointment with ${widget.doctorName} was booked successfully.',
        btnOkText: 'Go to Appointments',
        btnOkOnPress: () {
          if (context.mounted) {
            context.go(AppRoutes.patientAppointments);
          }
        },
      ).show();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      showPremiumBackground: true,
      padding: EdgeInsets.zero,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ElevatedButton.icon(
            onPressed: _bookAppointment,
            icon: const Icon(Icons.calendar_month_rounded),
            label: const Text('Book Appointment'),
          ),
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Doctor Details',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 4 / 3,
                            child: widget.doctorImageUrl == null ||
                                    widget.doctorImageUrl!.trim().isEmpty
                                ? Container(
                                    color: Colors.white12,
                                    child: const Icon(
                                      Icons.person_rounded,
                                      size: 64,
                                      color: Colors.white70,
                                    ),
                                  )
                                : Hero(
                                    tag: 'doctor-image-${widget.doctorId}',
                                    child: _PremiumNetworkImage(
                                      imageUrl: widget.doctorImageUrl!,
                                      fit: BoxFit.cover,
                                      fallbackIconSize: 48,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.doctorName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 19,
                                ),
                              ),
                            ),
                            if (widget.doctorVerified)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.greenAccent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      color: Colors.greenAccent,
                                      size: 16,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Verified',
                                      style: TextStyle(
                                        color: Colors.greenAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InfoChip(
                              icon: Icons.medical_services_rounded,
                              text: widget.specializationName,
                            ),
                            _InfoChip(
                              icon: Icons.local_hospital_rounded,
                              text: widget.hospitalName,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Book Appointment',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _notesController,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Optional note for booking',
                            hintStyle: TextStyle(color: Colors.white60),
                          ),
                          maxLines: 4,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white70, size: 14),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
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
            size: fallbackIconSize + 8,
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
