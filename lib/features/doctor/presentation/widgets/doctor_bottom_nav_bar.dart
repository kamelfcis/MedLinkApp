import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/responsive.dart';

class DoctorBottomNavBar extends StatelessWidget {
  const DoctorBottomNavBar({required this.currentIndex, super.key});

  final int currentIndex;

  static const _routes = <String>[
    AppRoutes.doctorDashboard,
    AppRoutes.doctorQueue,
    AppRoutes.doctorConversations,
    AppRoutes.settings,
  ];

  @override
  Widget build(BuildContext context) {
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
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.local_hospital_outlined),
                  selectedIcon: Icon(Icons.local_hospital_rounded),
                  label: 'Queue',
                ),
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline_rounded),
                  selectedIcon: Icon(Icons.chat_bubble_rounded),
                  label: 'Chats',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
