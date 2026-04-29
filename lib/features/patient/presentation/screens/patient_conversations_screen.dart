import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/glass_card.dart';
import '../../../../shared/widgets/gradient_scaffold.dart';
import '../../../../shared/widgets/premium_state_widgets.dart';
import '../providers/patient_providers.dart';
import '../widgets/patient_bottom_nav_bar.dart';

class PatientConversationsScreen extends ConsumerWidget {
  const PatientConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncConversations = ref.watch(patientConversationsStreamProvider);

    return GradientScaffold(
      showPremiumBackground: true,
      bottomNavigationBar: const PatientBottomNavBar(currentIndex: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.chatsTab,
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
          Expanded(
            child: asyncConversations.when(
              loading: () => const PremiumListSkeleton(),
              error: (error, stack) => PremiumErrorState(
                message: '$error',
                onRetry: () => ref.invalidate(patientConversationsStreamProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const PremiumEmptyState(
                    title: 'No conversations yet',
                    subtitle: 'Start by booking with a doctor and chatting.',
                    icon: Icons.chat_bubble_outline_rounded,
                  );
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final dateLabel =
                        '${item.appointmentDate.day.toString().padLeft(2, '0')}/${item.appointmentDate.month.toString().padLeft(2, '0')}/${item.appointmentDate.year}';
                    return GlassCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item.doctorName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          'Appointment: $dateLabel • ${item.appointmentStatus.toUpperCase()}\n${item.lastMessage ?? 'No messages yet'}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: item.unreadCount > 0
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.greenAccent.withValues(
                                    alpha: 0.9,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${item.unreadCount}',
                                  style: const TextStyle(
                                    color: Color(0xFF05220F),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.chat_bubble_outline_rounded,
                                color: Colors.white70,
                              ),
                        leading: CircleAvatar(
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          child: const Icon(
                            Icons.medical_services_rounded,
                            color: Colors.white,
                          ),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PatientMessagesScreen(
                              conversationId: item.id,
                              title: '${item.doctorName} • $dateLabel',
                            ),
                          ),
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

class PatientMessagesScreen extends ConsumerStatefulWidget {
  const PatientMessagesScreen({
    required this.conversationId,
    required this.title,
    super.key,
  });

  final String conversationId;
  final String title;

  @override
  ConsumerState<PatientMessagesScreen> createState() =>
      _PatientMessagesScreenState();
}

class _PatientMessagesScreenState extends ConsumerState<PatientMessagesScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_PendingChatBubble> _pendingBubbles = <_PendingChatBubble>[];

  String? get _currentUserId => Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _markRead());
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _markRead() async {
    final viewerId = _currentUserId;
    if (viewerId == null) return;
    await ref
        .read(patientConversationReadControllerProvider.notifier)
        .markRead(conversationId: widget.conversationId, viewerId: viewerId);
  }

  Future<void> _sendMessage() async {
    final senderId = _currentUserId;
    if (senderId == null) return;
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    final draft = _PendingChatBubble(
      id: 'pending-${DateTime.now().microsecondsSinceEpoch}',
      text: text,
      createdAt: DateTime.now(),
    );
    setState(() {
      _pendingBubbles.add(draft);
      _textController.clear();
    });
    _scrollToBottom();
    try {
      await ref
          .read(patientMessageSendControllerProvider.notifier)
          .send(
            conversationId: widget.conversationId,
            senderId: senderId,
            messageText: text,
          );
      if (!mounted) return;
      ref.invalidate(patientMessagesStreamProvider(widget.conversationId));
      await _markRead();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pendingBubbles.removeWhere((element) => element.id == draft.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 160,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final asyncMessages = ref.watch(
      patientMessagesStreamProvider(widget.conversationId),
    );
    final senderId = _currentUserId;
    final isSending = ref.watch(patientMessageSendControllerProvider).isLoading;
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
                tooltip: 'Back',
              ),
              Expanded(
                child: Text(
                  widget.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const SizedBox(height: 10),
          Expanded(
            child: asyncMessages.when(
              loading: () => const PremiumListSkeleton(itemCount: 6),
              error: (error, stack) => PremiumErrorState(
                message: '$error',
                onRetry: () => ref.invalidate(
                  patientMessagesStreamProvider(widget.conversationId),
                ),
              ),
              data: (items) {
                bool isSynced(_PendingChatBubble pending) {
                  return items.any((item) {
                    final isMine = senderId != null && item.senderId == senderId;
                    if (!isMine) return false;
                    final sameText = item.messageText.trim() == pending.text.trim();
                    final closeInTime = item.createdAt
                            .difference(pending.createdAt)
                            .inSeconds
                            .abs() <=
                        120;
                    return sameText && closeInTime;
                  });
                }

                final pendingToKeep = _pendingBubbles
                    .where((pending) => !isSynced(pending))
                    .toList();
                if (pendingToKeep.length != _pendingBubbles.length) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() {
                      _pendingBubbles
                        ..clear()
                        ..addAll(pendingToKeep);
                    });
                  });
                }

                final sortedItems = [...items]
                  ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
                final sortedPending = [...pendingToKeep]
                  ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
                final mergedBubbles = <({DateTime at, Widget bubble})>[
                  ...sortedItems.map(
                    (item) => (
                      at: item.createdAt,
                      bubble: _MessageBubble(
                        text: item.messageText,
                        isMine: senderId != null && item.senderId == senderId,
                        timestamp: item.createdAt,
                        senderLabel:
                            senderId != null && item.senderId == senderId
                            ? 'You'
                            : 'Doctor',
                        pending: false,
                      ),
                    ),
                  ),
                  ...sortedPending.map(
                    (item) => (
                      at: item.createdAt,
                      bubble: _MessageBubble(
                        text: item.text,
                        isMine: true,
                        timestamp: item.createdAt,
                        senderLabel: 'You',
                        pending: true,
                      ),
                    ),
                  ),
                ]..sort((a, b) => a.at.compareTo(b.at));
                final messageBubbles = mergedBubbles
                    .map((entry) => entry.bubble)
                    .toList();
                if (messageBubbles.isEmpty) {
                  return const PremiumEmptyState(
                    title: 'No messages yet',
                    subtitle: 'Start the conversation now.',
                    icon: Icons.mark_unread_chat_alt_rounded,
                  );
                }
                _scrollToBottom();
                return ListView.separated(
                  controller: _scrollController,
                  itemCount: messageBubbles.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) => messageBubbles[index],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          GlassCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Attachments coming soon',
                  onPressed: null,
                  icon: const Icon(Icons.attach_file_rounded),
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    minLines: 1,
                    maxLines: 4,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: InputBorder.none,
                      hintStyle: TextStyle(color: Colors.white60),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _textController.text.trim().isNotEmpty
                        ? Colors.greenAccent.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _textController.text.trim().isNotEmpty ? 'Typing...' : 'Ready',
                    style: TextStyle(
                      color: _textController.text.trim().isNotEmpty
                          ? Colors.greenAccent
                          : Colors.white70,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: isSending ? null : _sendMessage,
                  icon: isSending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.text,
    required this.isMine,
    required this.timestamp,
    required this.senderLabel,
    required this.pending,
  });

  final String text;
  final bool isMine;
  final DateTime timestamp;
  final String senderLabel;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final timeLabel =
        '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            gradient: isMine
                ? const LinearGradient(
                    colors: [Color(0xFF8EF2CC), Color(0xFF5EE4CE)],
                  )
                : LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.16),
                      Colors.white.withValues(alpha: 0.08),
                    ],
                  ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isMine
                          ? const Color(0xFF062A11)
                          : Colors.white.withValues(alpha: 0.16))
                      .withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  senderLabel,
                  style: TextStyle(
                    color: isMine ? const Color(0xFF062A11) : Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                text,
                style: TextStyle(
                  color: isMine ? const Color(0xFF062A11) : Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeLabel,
                    style: TextStyle(
                      color: isMine
                          ? const Color(0xFF062A11).withValues(alpha: 0.75)
                          : Colors.white60,
                      fontSize: 11,
                    ),
                  ),
                  if (pending) ...[
                    const SizedBox(width: 6),
                    const SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(strokeWidth: 1.5),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingChatBubble {
  const _PendingChatBubble({
    required this.id,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String text;
  final DateTime createdAt;
}
