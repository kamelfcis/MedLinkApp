import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/app_loading_indicator.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../providers/patient_providers.dart';

class PatientHealthEntriesScreen extends ConsumerStatefulWidget {
  const PatientHealthEntriesScreen({super.key});

  @override
  ConsumerState<PatientHealthEntriesScreen> createState() =>
      _PatientHealthEntriesScreenState();
}

class _PatientHealthEntriesScreenState
    extends ConsumerState<PatientHealthEntriesScreen> {
  final _allergyFormKey = GlobalKey<FormState>();
  final _conditionFormKey = GlobalKey<FormState>();

  final _allergenController = TextEditingController();
  final _reactionController = TextEditingController();
  final _conditionNameController = TextEditingController();
  final _conditionNotesController = TextEditingController();

  String _severity = 'Moderate';
  DateTime? _diagnosedAt;

  @override
  void dispose() {
    _allergenController.dispose();
    _reactionController.dispose();
    _conditionNameController.dispose();
    _conditionNotesController.dispose();
    super.dispose();
  }

  Future<void> _addAllergy() async {
    if (!_allergyFormKey.currentState!.validate()) return;
    final patientId = ref.read(currentPatientIdProvider);
    if (patientId == null) return;
    try {
      await ref
          .read(patientHealthEntryControllerProvider.notifier)
          .addAllergy(
            patientId: patientId,
            allergenName: _allergenController.text,
            reaction: _reactionController.text,
            severity: _severity,
          );
      _allergenController.clear();
      _reactionController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Allergy saved successfully.')),
        );
      }
    } catch (error) {
      if (!mounted) return;
      final message = error is AppFailure ? error.message : error.toString();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _pickDiagnosedAt() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _diagnosedAt ?? now,
      firstDate: DateTime(1960),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _diagnosedAt = picked);
    }
  }

  Future<void> _addCondition() async {
    if (!_conditionFormKey.currentState!.validate()) return;
    final patientId = ref.read(currentPatientIdProvider);
    if (patientId == null) return;
    try {
      await ref
          .read(patientHealthEntryControllerProvider.notifier)
          .addChronicCondition(
            patientId: patientId,
            conditionName: _conditionNameController.text,
            notes: _conditionNotesController.text,
            diagnosedAt: _diagnosedAt,
          );
      _conditionNameController.clear();
      _conditionNotesController.clear();
      setState(() => _diagnosedAt = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chronic condition saved successfully.'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      final message = error is AppFailure ? error.message : error.toString();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncAllergies = ref.watch(patientAllergiesProvider);
    final asyncConditions = ref.watch(patientChronicConditionsProvider);
    final busy = ref.watch(patientHealthEntryControllerProvider).isLoading;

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
              const Expanded(
                child: Text(
                  'My Health Profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: busy
                ? const AppLoadingIndicator()
                : ListView(
                    children: [
                      GlassCard(
                        child: Form(
                          key: _allergyFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Add Allergy',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _allergenController,
                                style: const TextStyle(color: Colors.white),
                                decoration: _inputDecoration('Allergen name'),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Allergen name is required'
                                    : null,
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _reactionController,
                                style: const TextStyle(color: Colors.white),
                                decoration: _inputDecoration(
                                  'Reaction (optional)',
                                ),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String>(
                                initialValue: _severity,
                                dropdownColor: const Color(0xFF16345D),
                                style: const TextStyle(color: Colors.white),
                                decoration: _inputDecoration('Severity'),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Mild',
                                    child: Text('Mild'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Moderate',
                                    child: Text('Moderate'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Severe',
                                    child: Text('Severe'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _severity = value);
                                  }
                                },
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.icon(
                                  onPressed: _addAllergy,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Save Allergy'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassCard(
                        child: Form(
                          key: _conditionFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Add Chronic Condition',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _conditionNameController,
                                style: const TextStyle(color: Colors.white),
                                decoration: _inputDecoration('Condition name'),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Condition name is required'
                                    : null,
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _conditionNotesController,
                                maxLines: 2,
                                style: const TextStyle(color: Colors.white),
                                decoration: _inputDecoration(
                                  'Notes (optional)',
                                ),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _pickDiagnosedAt,
                                icon: const Icon(Icons.calendar_today_rounded),
                                label: Text(
                                  _diagnosedAt == null
                                      ? 'Select diagnosis date (optional)'
                                      : 'Diagnosed: ${_diagnosedAt!.toLocal().toString().split(' ').first}',
                                ),
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.icon(
                                  onPressed: _addCondition,
                                  icon: const Icon(Icons.add_task_rounded),
                                  label: const Text('Save Condition'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Saved Allergies',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            asyncAllergies.when(
                              loading: () => const AppLoadingIndicator(),
                              error: (e, s) => Text(
                                '$e',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              data: (items) => items.isEmpty
                                  ? const Text(
                                      'No allergies added yet.',
                                      style: TextStyle(color: Colors.white70),
                                    )
                                  : Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: items
                                          .map(
                                            (a) => _TagChip(
                                              icon: Icons.warning_amber_rounded,
                                              title: a.allergenName,
                                              subtitle: a.severity,
                                            ),
                                          )
                                          .toList(),
                                    ),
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
                              'Saved Chronic Conditions',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            asyncConditions.when(
                              loading: () => const AppLoadingIndicator(),
                              error: (e, s) => Text(
                                '$e',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              data: (items) => items.isEmpty
                                  ? const Text(
                                      'No chronic conditions added yet.',
                                      style: TextStyle(color: Colors.white70),
                                    )
                                  : Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: items
                                          .map(
                                            (c) => _TagChip(
                                              icon: Icons.monitor_heart_rounded,
                                              title: c.conditionName,
                                              subtitle: c.diagnosedAt
                                                  ?.toLocal()
                                                  .toString()
                                                  .split(' ')
                                                  .first,
                                            ),
                                          )
                                          .toList(),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white60),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF34D0FF)),
      ),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.06),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.icon, required this.title, this.subtitle});

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFF7EE6FF), size: 16),
          const SizedBox(width: 6),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          if ((subtitle ?? '').trim().isNotEmpty) ...[
            const SizedBox(width: 6),
            Text(
              '• ${subtitle!}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}
