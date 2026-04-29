import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:medlink/l10n/app_localizations.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/responsive.dart';

class PatientBottomNavBar extends StatelessWidget {
  const PatientBottomNavBar({required this.currentIndex, super.key});

  final int currentIndex;

  static const _routes = <String>[
    AppRoutes.patientDashboard,
    AppRoutes.patientAppointments,
    AppRoutes.patientTimeline,
    AppRoutes.patientConversations,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final compact = Responsive.isCompact(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(compact ? 8 : 12, 0, compact ? 8 : 12, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              height: Responsive.navBarHeight(context),
              labelTextStyle: WidgetStatePropertyAll(
                TextStyle(
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              indicatorColor: const Color(0x8034D0FF),
            ),
            child: NavigationBar(
              selectedIndex: currentIndex,
              labelBehavior: compact
                  ? NavigationDestinationLabelBehavior.onlyShowSelected
                  : NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (index) {
                if (index == currentIndex) return;
                context.go(_routes[index]);
              },
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: l10n.homeTab,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.event_note_outlined),
                  selectedIcon: const Icon(Icons.event_note_rounded),
                  label: l10n.appointmentsTab,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.timeline_outlined),
                  selectedIcon: const Icon(Icons.timeline_rounded),
                  label: l10n.timelineTab,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  selectedIcon: const Icon(Icons.chat_bubble_rounded),
                  label: l10n.chatsTab,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
