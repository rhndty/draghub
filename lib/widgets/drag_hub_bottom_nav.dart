import 'package:flutter/material.dart';

import '../models/user_model.dart';
import '../theme/app_colors.dart';

class DragHubNavItem {
  const DragHubNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class DragHubBottomNav extends StatelessWidget {
  const DragHubBottomNav({
    super.key,
    required this.role,
    required this.currentIndex,
    required this.onDestinationSelected,
    this.roleItems,
  });

  final UserRole role;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Map<UserRole, List<DragHubNavItem>>? roleItems;

  static const Map<UserRole, List<DragHubNavItem>> defaultItems = {
    UserRole.member: [
      DragHubNavItem(
        label: 'Beranda',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
      ),
      DragHubNavItem(
        label: 'Jelajah',
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore,
      ),
      DragHubNavItem(
        label: 'Tiket',
        icon: Icons.confirmation_number_outlined,
        selectedIcon: Icons.confirmation_number,
      ),
      DragHubNavItem(
        label: 'Garasi',
        icon: Icons.garage_outlined,
        selectedIcon: Icons.garage,
      ),
      DragHubNavItem(
        label: 'Profil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
    ],
    UserRole.treasurer: [
      DragHubNavItem(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
      ),
      DragHubNavItem(
        label: 'Verifikasi',
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check,
      ),
      DragHubNavItem(
        label: 'Arus Kas',
        icon: Icons.account_balance_wallet_outlined,
        selectedIcon: Icons.account_balance_wallet,
      ),
      DragHubNavItem(
        label: 'Laporan',
        icon: Icons.analytics_outlined,
        selectedIcon: Icons.analytics,
      ),
      DragHubNavItem(
        label: 'Bayar',
        icon: Icons.payments_outlined,
        selectedIcon: Icons.payments,
      ),
    ],
    UserRole.secretary: [
      DragHubNavItem(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
      ),
      DragHubNavItem(
        label: 'Event',
        icon: Icons.event_outlined,
        selectedIcon: Icons.event,
      ),
      DragHubNavItem(
        label: 'Kehadiran',
        icon: Icons.qr_code_scanner,
        selectedIcon: Icons.qr_code_scanner,
      ),
      DragHubNavItem(
        label: 'Scrut',
        icon: Icons.straighten,
        selectedIcon: Icons.straighten,
      ),
    ],
    UserRole.president: [
      DragHubNavItem(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
      ),
      DragHubNavItem(
        label: 'Persetujuan',
        icon: Icons.approval_outlined,
        selectedIcon: Icons.approval,
      ),
      DragHubNavItem(
        label: 'Race Control',
        icon: Icons.sports_score_outlined,
        selectedIcon: Icons.sports_score,
      ),
      DragHubNavItem(
        label: 'Profil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
    ],
    UserRole.vicePresident: [
      DragHubNavItem(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
      ),
      DragHubNavItem(
        label: 'Persetujuan',
        icon: Icons.approval_outlined,
        selectedIcon: Icons.approval,
      ),
      DragHubNavItem(
        label: 'Race Control',
        icon: Icons.sports_score_outlined,
        selectedIcon: Icons.sports_score,
      ),
      DragHubNavItem(
        label: 'Profil',
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final items =
        (roleItems ?? defaultItems)[role] ?? defaultItems[UserRole.member]!;
    final safeIndex = currentIndex.clamp(0, items.length - 1);

    return NavigationBar(
      selectedIndex: safeIndex,
      onDestinationSelected: onDestinationSelected,
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primary.withValues(alpha: 0.10),
      elevation: 0,
      destinations: [
        for (final item in items)
          NavigationDestination(
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon, color: AppColors.primary),
            label: item.label,
          ),
      ],
    );
  }
}
