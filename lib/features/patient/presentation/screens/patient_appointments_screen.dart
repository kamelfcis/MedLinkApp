import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/premium_state_widgets.dart';
import '../../domain/entities/patient_appointment.dart';
import '../providers/patient_providers.dart';
import 'patient_conversations_screen.dart';
import '../widgets/patient_bottom_nav_bar.dart';

class PatientAppointmentsScreen extends ConsumerStatefulWidget {
  const PatientAppointmentsScreen({super.key});

  @override
  ConsumerState<PatientAppointmentsScreen> createState() =>
      _PatientAppointmentsScreenState();
}

class _PatientAppointmentsScreenState
    extends ConsumerState<PatientAppointmentsScreen> {
  String _selectedStatus = 'all';
  bool _sortAscending = true;
  final ScrollController _scrollController = ScrollController();
  final Set<String> _optimisticallyRemovedIds = <String>{};

  Future<void> _refreshAppointments() async {
    ref.invalidate(patientAppointmentsProvider);
    await ref.read(patientAppointmentsProvider.future);
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openAppointmentChat(PatientAppointment item) async {
    final actorId = ref.read(currentPatientIdProvider);
    if (actorId == null || !mounted) return;
    try {
      final conversationId = await ref
          .read(patientRepositoryProvider)
          .ensureAppointmentConversation(
            appointmentId: item.id,
            actorId: actorId,
          );
      if (!mounted || conversationId.isEmpty) return;
      final when =
          '${item.appointmentDate.day.toString().padLeft(2, '0')}/${item.appointmentDate.month.toString().padLeft(2, '0')}/${item.appointmentDate.year}';
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PatientMessagesScreen(
            conversationId: conversationId,
            title: '${item.doctorName} • $when',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncAppointments = ref.watch(patientAppointmentsStreamProvider);
    final isDeleting = ref
        .watch(patientAppointmentDeleteControllerProvider)
        .isLoading;

    return GradientScaffold(
      showPremiumBackground: true,
      bottomNavigationBar: const PatientBottomNavBar(currentIndex: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.appointmentsTab,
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StatusToggleChip(
                  label: 'All',
                  selected: _selectedStatus == 'all',
                  onTap: () => setState(() => _selectedStatus = 'all'),
                ),
                const SizedBox(width: 8),
                _StatusToggleChip(
                  label: 'Scheduled',
                  selected: _selectedStatus == 'scheduled',
                  onTap: () => setState(() => _selectedStatus = 'scheduled'),
                ),
                const SizedBox(width: 8),
                _StatusToggleChip(
                  label: 'Completed',
                  selected: _selectedStatus == 'completed',
                  onTap: () => setState(() => _selectedStatus = 'completed'),
                ),
                const SizedBox(width: 8),
                _StatusToggleChip(
                  label: 'Cancelled',
                  selected: _selectedStatus == 'cancelled',
                  onTap: () => setState(() => _selectedStatus = 'cancelled'),
                ),
                const SizedBox(width: 8),
                _StatusToggleChip(
                  label: _sortAscending ? 'Date ↑' : 'Date ↓',
                  selected: true,
                  onTap: () => setState(() => _sortAscending = !_sortAscending),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncAppointments.when(
              loading: () => const PremiumListSkeleton(),
              error: (error, stack) => PremiumErrorState(
                message: '$error',
                onRetry: () => ref.invalidate(patientAppointmentsProvider),
              ),
              data: (items) {
                final visibleItems = items
                    .where(
                      (item) => !_optimisticallyRemovedIds.contains(item.id),
                    )
                    .toList();
                final filtered = _selectedStatus == 'all'
                    ? visibleItems
                    : visibleItems
                          .where(
                            (item) =>
                                item.status.trim().toLowerCase() ==
                                _selectedStatus,
                          )
                          .toList();
                filtered.sort(
                  (a, b) => _sortAscending
                      ? a.appointmentDate.compareTo(b.appointmentDate)
                      : b.appointmentDate.compareTo(a.appointmentDate),
                );
                if (filtered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refreshAppointments,
                    child: ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 140),
                        PremiumEmptyState(
                          title: 'No appointments',
                          subtitle: 'No appointments for selected status.',
                          icon: Icons.event_busy_rounded,
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refreshAppointments,
                  child: ListView.separated(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _PremiumAppointmentCard(
                        item: item,
                        deleting: isDeleting,
                        onOpenChat: () => _openAppointmentChat(item),
                        onDelete: () async {
                          final patientId = ref.read(currentPatientIdProvider);
                          if (patientId == null || !context.mounted) return;
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) {
                              return AlertDialog(
                                title: const Text('Delete Appointment?'),
                                content: Text(
                                  'Delete appointment with ${item.doctorName}?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(true),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.redAccent,
                                    ),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              );
                            },
                          );
                          if (confirm != true || !context.mounted) return;
                          setState(() {
                            _optimisticallyRemovedIds.add(item.id);
                          });
                          try {
                            await ref
                                .read(
                                  patientAppointmentDeleteControllerProvider
                                      .notifier,
                                )
                                .delete(
                                  appointmentId: item.id,
                                  patientId: patientId,
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Appointment deleted.'),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            setState(() {
                              _optimisticallyRemovedIds.remove(item.id);
                            });
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text('$e')));
                          }
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumAppointmentCard extends StatelessWidget {
  const _PremiumAppointmentCard({
    required this.item,
    required this.onDelete,
    required this.onOpenChat,
    required this.deleting,
  });

  final PatientAppointment item;
  final VoidCallback onDelete;
  final VoidCallback onOpenChat;
  final bool deleting;

  @override
  Widget build(BuildContext context) {
    final date = item.appointmentDate;
    final status = item.status.trim().toLowerCase();
    final statusColor = switch (status) {
      'completed' => Colors.greenAccent,
      'cancelled' => Colors.redAccent,
      _ => Colors.orangeAccent,
    };
    final specialization = item.specializationName?.trim();
    final notes = item.notes?.trim();
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}  •  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return GlassCard(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.medical_services_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.doctorName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (specialization != null && specialization.isNotEmpty)
                Text(
                  specialization,
                  style: TextStyle(
                    color: Colors.cyanAccent.withValues(alpha: 0.95),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                dateLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontWeight: FontWeight.w500,
                  fontSize: 12.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                (notes == null || notes.isEmpty) ? 'No notes' : notes,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w500,
                  fontSize: 12.3,
                ),
              ),
            ],
          ),
          children: [
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(
                    icon: Icons.badge_outlined,
                    label: 'Doctor',
                    value: item.doctorName,
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                    icon: Icons.local_hospital_outlined,
                    label: 'Specialization',
                    value: (specialization == null || specialization.isEmpty)
                        ? 'Not specified'
                        : specialization,
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                    icon: Icons.event_note_rounded,
                    label: 'Notes',
                    value: (notes == null || notes.isEmpty)
                        ? 'No additional notes'
                        : notes,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: onOpenChat,
                      icon: const Icon(Icons.chat_rounded),
                      label: const Text('Open Appointment Chat'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: deleting ? null : onDelete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                      ),
                      label: const Text(
                        'Delete appointment',
                        style: TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _StatusToggleChip extends StatelessWidget {
  const _StatusToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [Color(0xFF8EF2CC), Color(0xFF62E7D0)],
                )
              : LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.12),
                    Colors.white.withValues(alpha: 0.07),
                  ],
                ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? const Color(0xFF7EECCB)
                : Colors.white.withValues(alpha: 0.26),
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF8EF2CC).withValues(alpha: 0.32),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF062A11) : Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white70, size: 16),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 12.8,
            ),
          ),
        ),
      ],
    );
  }
}
