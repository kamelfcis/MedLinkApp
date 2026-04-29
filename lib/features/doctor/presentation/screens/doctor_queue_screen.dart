import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:file_picker/file_picker.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/premium_state_widgets.dart';
import '../../domain/entities/doctor_care_history.dart';
import '../providers/doctor_providers.dart';
import 'doctor_conversations_screen.dart';
import '../widgets/doctor_bottom_nav_bar.dart';

class DoctorQueueScreen extends ConsumerStatefulWidget {
  const DoctorQueueScreen({super.key});

  @override
  ConsumerState<DoctorQueueScreen> createState() => _DoctorQueueScreenState();
}

class _DoctorQueueScreenState extends ConsumerState<DoctorQueueScreen> {
  String _selectedStatus = 'all';
  bool _sortAscending = true;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  DateTime? _selectedDay;
  TimeOfDay? _selectedTime;

  Future<void> _refreshQueue() async {
    ref.invalidate(doctorQueueProvider);
    ref.invalidate(doctorQueueStreamProvider);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _openAppointmentChat({
    required String appointmentId,
    required String patientName,
    required DateTime appointmentDate,
  }) async {
    final actorId = ref.read(currentDoctorIdProvider);
    if (actorId == null || !mounted) return;
    try {
      final conversationId = await ref
          .read(doctorRepositoryProvider)
          .ensureAppointmentConversation(
            appointmentId: appointmentId,
            actorId: actorId,
          );
      if (!mounted || conversationId.isEmpty) return;
      final when =
          '${appointmentDate.day.toString().padLeft(2, '0')}/${appointmentDate.month.toString().padLeft(2, '0')}/${appointmentDate.year}';
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DoctorMessagesScreen(
            conversationId: conversationId,
            title: '$patientName • $when',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final initial = _selectedDay ?? now;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
    );
    if (selected == null || !mounted) return;
    setState(() => _selectedDay = selected);
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (selected == null || !mounted) return;
    setState(() => _selectedTime = selected);
  }

  void _clearAdvancedFilters() {
    setState(() {
      _selectedDay = null;
      _selectedTime = null;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Future<void> _updateStatusWithFeedback({
    required String appointmentId,
    required String patientName,
    required String status,
  }) async {
    try {
      await ref
          .read(doctorAppointmentStatusControllerProvider.notifier)
          .updateStatus(appointmentId: appointmentId, status: status);

      await _refreshQueue();
      if (!mounted) return;
      AwesomeDialog(
        context: context,
        dialogType: DialogType.success,
        animType: AnimType.scale,
        title: 'Status Updated',
        desc:
            'Appointment for $patientName is now ${status.toUpperCase()}.',
        btnOkText: 'Great',
        btnOkOnPress: () {},
      ).show();
    } catch (e) {
      if (!mounted) return;
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.scale,
        title: 'Update Failed',
        desc: '$e',
        btnOkText: 'Close',
        btnOkOnPress: () {},
      ).show();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asyncQueue = ref.watch(doctorQueueStreamProvider);
    final updatingStatus = ref
        .watch(doctorAppointmentStatusControllerProvider)
        .isLoading;

    return GradientScaffold(
      showPremiumBackground: true,
      bottomNavigationBar: const DoctorBottomNavBar(currentIndex: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                tooltip: 'Back',
              ),
              Expanded(
                child: Text(
                  'Doctor Queue',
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
                _QueueChip(
                  label: 'All',
                  selected: _selectedStatus == 'all',
                  onTap: () => setState(() => _selectedStatus = 'all'),
                ),
                const SizedBox(width: 8),
                _QueueChip(
                  label: 'Scheduled',
                  selected: _selectedStatus == 'scheduled',
                  onTap: () => setState(() => _selectedStatus = 'scheduled'),
                ),
                const SizedBox(width: 8),
                _QueueChip(
                  label: 'Completed',
                  selected: _selectedStatus == 'completed',
                  onTap: () => setState(() => _selectedStatus = 'completed'),
                ),
                const SizedBox(width: 8),
                _QueueChip(
                  label: 'Cancelled',
                  selected: _selectedStatus == 'cancelled',
                  onTap: () => setState(() => _selectedStatus = 'cancelled'),
                ),
                const SizedBox(width: 8),
                _QueueChip(
                  label: _sortAscending ? 'Date ↑' : 'Date ↓',
                  selected: true,
                  onTap: () => setState(() => _sortAscending = !_sortAscending),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.trim().toLowerCase()),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search patient, ID, or specialization',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Colors.white70,
                    ),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white70,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _QueueChip(
                        label: _selectedDay == null
                            ? 'Pick Day'
                            : '${_selectedDay!.day.toString().padLeft(2, '0')}/${_selectedDay!.month.toString().padLeft(2, '0')}/${_selectedDay!.year}',
                        selected: _selectedDay != null,
                        onTap: _pickDay,
                      ),
                      const SizedBox(width: 8),
                      _QueueChip(
                        label: _selectedTime == null
                            ? 'Pick Time'
                            : '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
                        selected: _selectedTime != null,
                        onTap: _pickTime,
                      ),
                      const SizedBox(width: 8),
                      _QueueChip(
                        label: 'Clear Filters',
                        selected:
                            _selectedDay != null ||
                            _selectedTime != null ||
                            _searchQuery.isNotEmpty,
                        onTap: _clearAdvancedFilters,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asyncQueue.when(
              loading: () => const PremiumListSkeleton(),
              error: (error, stack) => PremiumErrorState(
                message: '$error',
                onRetry: () => ref.invalidate(doctorQueueProvider),
              ),
              data: (items) {
                final filtered = _selectedStatus == 'all'
                    ? items
                    : items
                          .where(
                            (e) =>
                                e.status.trim().toLowerCase() == _selectedStatus,
                          )
                          .toList();
                final searched = filtered.where((item) {
                  final query = _searchQuery;
                  if (query.isEmpty) return true;
                  final specialization =
                      (item.specializationName ?? '').toLowerCase();
                  return item.patientName.toLowerCase().contains(query) ||
                      item.patientId.toLowerCase().contains(query) ||
                      specialization.contains(query);
                }).toList();
                final dayFiltered = _selectedDay == null
                    ? searched
                    : searched.where((item) {
                        final d = item.appointmentDate;
                        return d.year == _selectedDay!.year &&
                            d.month == _selectedDay!.month &&
                            d.day == _selectedDay!.day;
                      }).toList();
                final timeFiltered = _selectedTime == null
                    ? dayFiltered
                    : dayFiltered.where((item) {
                        final d = item.appointmentDate;
                        return d.hour == _selectedTime!.hour &&
                            d.minute == _selectedTime!.minute;
                      }).toList();
                timeFiltered.sort(
                  (a, b) => _sortAscending
                      ? a.appointmentDate.compareTo(b.appointmentDate)
                      : b.appointmentDate.compareTo(a.appointmentDate),
                );
                if (timeFiltered.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refreshQueue,
                    child: ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 140),
                        PremiumEmptyState(
                          title: 'Queue is clear',
                          subtitle: 'No appointments in this filter.',
                          icon: Icons.event_available_rounded,
                        ),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refreshQueue,
                  child: ListView.separated(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: timeFiltered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = timeFiltered[index];
                      return _DoctorQueuePremiumCard(
                        patientName: item.patientName,
                        patientId: item.patientId,
                        patientImageUrl: item.patientImageUrl,
                        specializationName: item.specializationName,
                        date: item.appointmentDate,
                        status: item.status,
                        notes: item.notes,
                        loading: updatingStatus,
                        onOpenCare: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DoctorCareEntryScreen(
                              patientId: item.patientId,
                              patientName: item.patientName,
                            ),
                          ),
                        ),
                      onOpenChat: () => _openAppointmentChat(
                        appointmentId: item.appointmentId,
                        patientName: item.patientName,
                        appointmentDate: item.appointmentDate,
                      ),
                        onSetStatus: (status) async {
                          if (item.status.trim().toLowerCase() == status) return;
                          await _updateStatusWithFeedback(
                            appointmentId: item.appointmentId,
                            patientName: item.patientName,
                            status: status,
                          );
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

class _QueueChip extends StatelessWidget {
  const _QueueChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: [Color(0xFF8EF2CC), Color(0xFF62E7D0)])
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
                : Colors.white.withValues(alpha: 0.24),
          ),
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

class _DoctorQueuePremiumCard extends StatelessWidget {
  const _DoctorQueuePremiumCard({
    required this.patientName,
    required this.patientId,
    required this.patientImageUrl,
    required this.specializationName,
    required this.date,
    required this.status,
    required this.notes,
    required this.onOpenCare,
    required this.onOpenChat,
    required this.onSetStatus,
    required this.loading,
  });

  final String patientName;
  final String patientId;
  final String? patientImageUrl;
  final String? specializationName;
  final DateTime date;
  final String status;
  final String? notes;
  final VoidCallback onOpenCare;
  final VoidCallback onOpenChat;
  final ValueChanged<String> onSetStatus;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.trim().toLowerCase();
    final statusColor = switch (normalizedStatus) {
      'completed' => Colors.greenAccent,
      'cancelled' => Colors.redAccent,
      _ => Colors.orangeAccent,
    };
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}  •  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return GlassCard(
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: (patientImageUrl == null || patientImageUrl!.trim().isEmpty)
                      ? const Icon(
                          Icons.person_rounded,
                          color: Colors.white70,
                        )
                      : Image.network(
                          patientImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, error, stackTrace) => const Icon(
                            Icons.person_rounded,
                            color: Colors.white70,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patientName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (specializationName == null ||
                                specializationName!.trim().isEmpty)
                            ? 'Specialization unavailable'
                            : specializationName!,
                        style: TextStyle(
                          color: Colors.cyanAccent.withValues(alpha: 0.95),
                          fontSize: 12.2,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: statusColor.withValues(alpha: 0.8)),
                  ),
                  child: Text(
                    normalizedStatus.toUpperCase(),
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
            Text(
              dateLabel,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Patient ID: $patientId',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 11.7,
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
                Text(
                  (notes == null || notes!.trim().isEmpty)
                      ? 'No notes for this appointment.'
                      : notes!,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                _StatusToggleGroup(
                  currentStatus: normalizedStatus,
                  enabled: !loading,
                  onChanged: onSetStatus,
                ),
                const SizedBox(height: 10),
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
                  child: FilledButton.icon(
                    onPressed: onOpenCare,
                    icon: const Icon(Icons.note_add_rounded),
                    label: const Text('Open Care Entry'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusToggleGroup extends StatelessWidget {
  const _StatusToggleGroup({
    required this.currentStatus,
    required this.enabled,
    required this.onChanged,
  });

  final String currentStatus;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget buildItem({
      required String label,
      required String value,
    }) {
      final isSelected = currentStatus == value;
      final accent = switch (value) {
        'completed' => const Color(0xFF56F0A9),
        'cancelled' => const Color(0xFFFF6F8D),
        _ => const Color(0xFFFFC86A),
      };
      final icon = switch (value) {
        'completed' => Icons.check_circle_rounded,
        'cancelled' => Icons.cancel_rounded,
        _ => Icons.schedule_rounded,
      };
      return InkWell(
        onTap: enabled ? () => onChanged(value) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minWidth: 112),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isSelected
                  ? [
                      accent.withValues(alpha: 0.97),
                      accent.withValues(alpha: 0.8),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.04),
                    ],
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected
                  ? accent.withValues(alpha: 0.95)
                  : Colors.white.withValues(alpha: 0.2),
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.38),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? const Color(0xFF05160E) : accent,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF05160E) : Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            buildItem(label: 'Scheduled', value: 'scheduled'),
            const SizedBox(width: 6),
            buildItem(label: 'Completed', value: 'completed'),
            const SizedBox(width: 6),
            buildItem(label: 'Cancelled', value: 'cancelled'),
          ],
        ),
      ),
    );
  }
}

class DoctorCareEntryScreen extends ConsumerStatefulWidget {
  const DoctorCareEntryScreen({
    required this.patientId,
    required this.patientName,
    super.key,
  });

  final String patientId;
  final String patientName;

  @override
  ConsumerState<DoctorCareEntryScreen> createState() =>
      _DoctorCareEntryScreenState();
}

class _DoctorCareEntryScreenState extends ConsumerState<DoctorCareEntryScreen> {
  final _diagnosisCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _medCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  final _instructionsCtrl = TextEditingController();
  final _labNameCtrl = TextEditingController();
  final _labResultCtrl = TextEditingController();
  final _scanTypeCtrl = TextEditingController();
  final _scanUrlCtrl = TextEditingController();
  final _scanNotesCtrl = TextEditingController();
  List<int>? _labAttachmentBytes;
  String? _labAttachmentName;
  String? _labAttachmentMimeType;
  List<int>? _scanAttachmentBytes;
  String? _scanAttachmentName;
  String? _scanAttachmentMimeType;

  String _mimeFromName(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _pickLabAttachment() async {
    final picked = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    final file = picked?.files.firstOrNull;
    if (file == null || file.bytes == null) return;
    setState(() {
      _labAttachmentBytes = file.bytes;
      _labAttachmentName = file.name;
      _labAttachmentMimeType = _mimeFromName(file.name);
    });
  }

  Future<void> _pickScanAttachment() async {
    final picked = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    final file = picked?.files.firstOrNull;
    if (file == null || file.bytes == null) return;
    setState(() {
      _scanAttachmentBytes = file.bytes;
      _scanAttachmentName = file.name;
      _scanAttachmentMimeType = _mimeFromName(file.name);
    });
  }

  @override
  void dispose() {
    _diagnosisCtrl.dispose();
    _notesCtrl.dispose();
    _medCtrl.dispose();
    _dosageCtrl.dispose();
    _durationCtrl.dispose();
    _instructionsCtrl.dispose();
    _labNameCtrl.dispose();
    _labResultCtrl.dispose();
    _scanTypeCtrl.dispose();
    _scanUrlCtrl.dispose();
    _scanNotesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(doctorActionControllerProvider).isLoading;
    final controller = ref.read(doctorActionControllerProvider.notifier);
    final historyAsync = ref.watch(doctorCareHistoryProvider(widget.patientId));

    Future<void> runAction(Future<void> Function() action) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await action();
        ref.invalidate(doctorCareHistoryProvider(widget.patientId));
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Saved successfully.')),
        );
      } catch (e) {
        if (!mounted) return;
        messenger.showSnackBar(SnackBar(content: Text('$e')));
      }
    }

    return GradientScaffold(
      showPremiumBackground: true,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  tooltip: 'Back',
                ),
                Expanded(
                  child: Text(
                    'Care Entry • ${widget.patientName}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const SizedBox(height: 12),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Previously Saved Care Data',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  historyAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white70),
                      ),
                    ),
                    error: (error, stackTrace) => Text(
                      '$error',
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                    data: (history) => _CareHistorySection(history: history),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                children: [
                  TextField(
                    controller: _diagnosisCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Diagnosis'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: loading
                        ? null
                        : () => runAction(
                            () => controller.addDiagnosis(
                              patientId: widget.patientId,
                              diagnosis: _diagnosisCtrl.text.trim(),
                              notes: _notesCtrl.text.trim(),
                            ),
                          ),
                    child: const Text('Save Diagnosis'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                children: [
                  TextField(
                    controller: _medCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Medication'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _dosageCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Dosage'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _durationCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Duration'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _instructionsCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Instructions',
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: loading
                        ? null
                        : () => runAction(
                            () => controller.addPrescription(
                              patientId: widget.patientId,
                              medicationName: _medCtrl.text.trim(),
                              dosage: _dosageCtrl.text.trim(),
                              duration: _durationCtrl.text.trim(),
                              instructions: _instructionsCtrl.text.trim(),
                            ),
                          ),
                    child: const Text('Save Prescription'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                children: [
                  TextField(
                    controller: _labNameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Lab test name',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _labResultCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Lab result'),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: loading
                        ? null
                        : () => runAction(
                            () => controller.addLabTest(
                              patientId: widget.patientId,
                              testName: _labNameCtrl.text.trim(),
                              resultValue: _labResultCtrl.text.trim(),
                              attachmentBytes: _labAttachmentBytes,
                              attachmentFileName: _labAttachmentName,
                              attachmentMimeType: _labAttachmentMimeType,
                            ),
                          ),
                    child: const Text('Save Lab Test'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: loading ? null : _pickLabAttachment,
                    icon: const Icon(Icons.attach_file_rounded),
                    label: Text(
                      _labAttachmentName == null
                          ? 'Upload Lab Attachment'
                          : 'Attached: $_labAttachmentName',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                children: [
                  TextField(
                    controller: _scanTypeCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Scan type'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _scanUrlCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Scan file URL (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _scanNotesCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Scan notes'),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: loading
                        ? null
                        : () => runAction(
                            () => controller.addScan(
                              patientId: widget.patientId,
                              scanType: _scanTypeCtrl.text.trim(),
                              fileUrl: _scanUrlCtrl.text.trim(),
                              notes: _scanNotesCtrl.text.trim(),
                              attachmentBytes: _scanAttachmentBytes,
                              attachmentFileName: _scanAttachmentName,
                              attachmentMimeType: _scanAttachmentMimeType,
                            ),
                          ),
                    child: const Text('Save Scan'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: loading ? null : _pickScanAttachment,
                    icon: const Icon(Icons.attach_file_rounded),
                    label: Text(
                      _scanAttachmentName == null
                          ? 'Upload Scan Attachment'
                          : 'Attached: $_scanAttachmentName',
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

class _CareHistorySection extends StatelessWidget {
  const _CareHistorySection({required this.history});

  final DoctorCareHistory history;

  @override
  Widget build(BuildContext context) {
    final hasAny = history.diagnoses.isNotEmpty ||
        history.prescriptions.isNotEmpty ||
        history.labTests.isNotEmpty ||
        history.scans.isNotEmpty;
    if (!hasAny) {
      return Text(
        'No previous records saved yet for this patient.',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.78),
          fontSize: 12.8,
        ),
      );
    }

    return Column(
      children: [
        _HistoryGroup(
          title: 'Diagnosis',
          icon: Icons.medical_information_rounded,
          children: history.diagnoses
              .map(
                (item) => _HistoryTile(
                  title: item.diagnosis,
                  subtitle: item.notes.trim().isEmpty ? 'No notes' : item.notes,
                  timestamp: item.createdAt,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        _HistoryGroup(
          title: 'Prescriptions',
          icon: Icons.medication_rounded,
          children: history.prescriptions
              .map(
                (item) => _HistoryTile(
                  title: item.medicationName,
                  subtitle:
                      'Dosage: ${item.dosage} • Duration: ${item.duration}\n${item.instructions.trim().isEmpty ? '-' : item.instructions}',
                  timestamp: item.createdAt,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        _HistoryGroup(
          title: 'Lab Tests',
          icon: Icons.science_rounded,
          children: history.labTests
              .map(
                (item) => _HistoryTile(
                  title: '${item.testName} (${item.resultValue})',
                  subtitle:
                      'Range: ${item.normalRange ?? '-'} • Unit: ${item.unit ?? '-'}${(item.fileUrl ?? '').trim().isEmpty ? '' : '\nFile: ${item.fileUrl}'}',
                  timestamp: item.createdAt,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        _HistoryGroup(
          title: 'Scans',
          icon: Icons.document_scanner_rounded,
          children: history.scans
              .map(
                (item) => _HistoryTile(
                  title: item.scanType,
                  subtitle:
                      '${item.notes.trim().isEmpty ? 'No notes' : item.notes}${(item.fileUrl ?? '').trim().isEmpty ? '' : '\nFile: ${item.fileUrl}'}',
                  timestamp: item.createdAt,
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _HistoryGroup extends StatelessWidget {
  const _HistoryGroup({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        initiallyExpanded: false,
        collapsedIconColor: Colors.white70,
        iconColor: Colors.white,
        leading: Icon(icon, color: Colors.white),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          children.isEmpty ? 'No records' : '${children.length} records',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
        ),
        children: children.isEmpty
            ? [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'No records yet.',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.65)),
                  ),
                ),
              ]
            : children,
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.title,
    required this.subtitle,
    required this.timestamp,
  });

  final String title;
  final String subtitle;
  final DateTime timestamp;

  @override
  Widget build(BuildContext context) {
    final time =
        '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}/${timestamp.year} ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            time,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.58),
              fontSize: 11.2,
            ),
          ),
        ],
      ),
    );
  }
}
