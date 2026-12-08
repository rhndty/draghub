import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../models/user_model.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/drag_hub_bottom_nav.dart';
import '../../../widgets/drag_hub_role_header.dart';
import 'sekretaris_attendance_screen.dart';
import 'sekretaris_dashboard_screen.dart';
import 'sekretaris_event_screen.dart';
import 'sekretaris_scrut_screen.dart';

class SekretarisPortalScreen extends StatefulWidget {
  const SekretarisPortalScreen({super.key});
  @override
  State<SekretarisPortalScreen> createState() => _SekretarisPortalScreenState();
}

class _SekretarisPortalScreenState extends State<SekretarisPortalScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      SekretarisDashboardScreen(
        onOpenEvents: () => setState(() => _index = 1),
        onOpenAttendance: () => setState(() => _index = 2),
        onOpenScrut: () => setState(() => _index = 3),
      ),
      SekretarisEventScreen(),
      SekretarisAttendanceScreen(),
      SekretarisScrutScreen(),
    ];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          DragHubRoleHeader(
            title: _headerTitle,
            subtitle: _headerSubtitle,
            roleLabel: 'SEKRETARIS',
            icon: Icons.edit_note,
            onBack: _index == 0 ? null : () => setState(() => _index = 0),
            onLogout: () => FirebaseAuth.instance.signOut(),
          ),
          Expanded(child: pages[_index]),
        ],
      ),
      bottomNavigationBar: DragHubBottomNav(
        role: UserRole.secretary,
        currentIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
      ),
    );
  }

  String get _headerTitle => switch (_index) {
    0 => 'Dashboard Sekretaris',
    1 => 'Kelola Event',
    2 => 'Absensi QR',
    _ => 'Scrutineering',
  };

  String get _headerSubtitle => switch (_index) {
    0 => 'DRAGHUB SECRETARIAT CONTROL',
    1 => 'ADMINISTRASI & PENGELOLAAN EVENT',
    2 => 'VERIFIKASI KEHADIRAN PADDOCK',
    _ => 'INSPEKSI TEKNIS PADDOCK',
  };
}
