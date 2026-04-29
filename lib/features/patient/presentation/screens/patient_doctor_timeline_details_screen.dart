import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../domain/entities/patient_doctor_timeline_entry.dart';
import '../providers/patient_providers.dart';

class PatientDoctorTimelineDetailsScreen extends ConsumerWidget {
  const PatientDoctorTimelineDetailsScreen({
    required this.doctorId,
    required this.doctorName,
    required this.specializationName,
    super.key,
  });

  final String doctorId;
  final String doctorName;
  final String specializationName;

  IconData _iconForType(String type) {
    switch (type) {
      case 'medical_record':
        return Icons.assignment_rounded;
      case 'prescription':
        return Icons.medication_rounded;
      case 'scan':
        return Icons.document_scanner_rounded;
      case 'lab_test':
        return Icons.biotech_rounded;
      default:
        return Icons.note_alt_rounded;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'medical_record':
        return const Color(0xFF4DD0E1);
      case 'prescription':
        return const Color(0xFF8BC34A);
      case 'scan':
        return const Color(0xFFFFC107);
      case 'lab_test':
        return const Color(0xFF7E57C2);
      default:
        return const Color(0xFF90CAF9);
    }
  }

  String _labelForType(String type) {
    switch (type) {
      case 'medical_record':
        return 'Medical Record';
      case 'prescription':
        return 'Prescription';
      case 'scan':
        return 'Scan';
      case 'lab_test':
        return 'Lab Test';
      default:
        return 'Entry';
    }
  }

  Future<void> _openAttachment(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Invalid attachment URL.')));
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open attachment.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncEntries = ref.watch(patientTimelineByDoctorProvider(doctorId));

    return GradientScaffold(
      showPremiumBackground: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctorName,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      specializationName,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncEntries.when(
              loading: () => const AppLoadingIndicator(),
              error: (error, stack) => Center(
                child: Text(
                  '$error',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return const Center(
                    child: Text(
                      'No timeline entries for this doctor yet.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return _DoctorTimelineEntryCard(
                      entry: entry,
                      icon: _iconForType(entry.entryType),
                      typeColor: _colorForType(entry.entryType),
                      typeLabel: _labelForType(entry.entryType),
                      onOpenAttachment: (url) => _openAttachment(context, url),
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

class _DoctorTimelineEntryCard extends StatelessWidget {
  const _DoctorTimelineEntryCard({
    required this.entry,
    required this.icon,
    required this.typeColor,
    required this.typeLabel,
    required this.onOpenAttachment,
  });

  final PatientDoctorTimelineEntry entry;
  final IconData icon;
  final Color typeColor;
  final String typeLabel;
  final void Function(String url) onOpenAttachment;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: typeColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  typeLabel,
                  style: TextStyle(
                    color: typeColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.84),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            entry.createdAt.toLocal().toString(),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 12,
            ),
          ),
          if ((entry.attachmentUrl ?? '').trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => onOpenAttachment(entry.attachmentUrl!),
                  icon: const Icon(Icons.attach_file_rounded),
                  label: const Text('Open Attachment'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
