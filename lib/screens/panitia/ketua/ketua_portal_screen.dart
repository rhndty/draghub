import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../models/event_registration_model.dart';
import '../../../models/kas_model.dart';
import '../../../models/race_result_model.dart';
import '../../../services/event_service.dart';
import '../../../services/kas_service.dart';
import '../../../services/telemetry_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/drag_hub_role_header.dart';
import '../shared/event_control_screen.dart';
import '../shared/race_timing_screen.dart';
import '../shared/scrut_screen.dart';

class KetuaPortalScreen extends StatefulWidget {
  const KetuaPortalScreen({super.key});

  @override
  State<KetuaPortalScreen> createState() => _KetuaPortalScreenState();
}

class _KetuaPortalScreenState extends State<KetuaPortalScreen> {
  int _index = 0;

  static const _navItems = <_ExecutiveNavItem>[
    _ExecutiveNavItem('Ringkasan', Icons.dashboard_outlined, Icons.dashboard),
    _ExecutiveNavItem('Event', Icons.flag_outlined, Icons.flag),
    _ExecutiveNavItem(
      'Keuangan',
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet,
    ),
    _ExecutiveNavItem('Log DQ', Icons.gavel_outlined, Icons.gavel),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _Overview(onTab: (index) => setState(() => _index = index)),
      EventControlScreen(
        onOpenTelemetry: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const RaceTimingScreen()),
        ),
      ),
      const _FinanceView(),
      const ScrutScreen(),
    ];
    return Scaffold(
      backgroundColor: _Colors.surface,
      body: Column(
        children: [
          DragHubRoleHeader(
            title: _headerTitle,
            subtitle: _headerSubtitle,
            roleLabel: 'KETUA',
            icon: Icons.sports_score,
            onBack: _index == 0 ? null : () => setState(() => _index = 0),
            onLogout: () => FirebaseAuth.instance.signOut(),
          ),
          Expanded(
            child: IndexedStack(index: _index, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: _ExecutiveBottomNav(
        currentIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
      ),
    );
  }

  String get _headerTitle => switch (_index) {
    0 => 'Ringkasan',
    1 => 'Event Approval & Control',
    2 => 'Laporan Keuangan',
    _ => 'Scrut Ulang & Log DQ',
  };

  String get _headerSubtitle => switch (_index) {
    0 => 'DRAGHUB EXECUTIVE CONTROL',
    1 => 'EKSEKUSI & VERIFIKASI RESMI',
    2 => 'TRANSPARANSI KAS KOMUNITAS',
    _ => 'AUDIT REGULASI & DISKUALIFIKASI',
  };
}

class _ExecutiveNavItem {
  const _ExecutiveNavItem(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _ExecutiveBottomNav extends StatelessWidget {
  const _ExecutiveBottomNav({
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
    decoration: const BoxDecoration(
      color: Color(0xF2F9F9FF),
      boxShadow: [_ExecutiveShadows.bottomNav],
    ),
    child: SizedBox(
      height: 64,
      child: Row(
        children: List.generate(_KetuaPortalScreenState._navItems.length, (i) {
          final item = _KetuaPortalScreenState._navItems[i];
          final selected = currentIndex == i;
          return Expanded(
            child: InkWell(
              onTap: () => onDestinationSelected(i),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 22,
                    color: selected
                        ? _Colors.primaryContainer
                        : _Colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    style: (selected ? _Text.navSelected : _Text.nav).copyWith(
                      color: selected
                          ? _Colors.primaryContainer
                          : _Colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    ),
  );
}

class _Overview extends StatelessWidget {
  const _Overview({required this.onTab});
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EventModel>>(
      stream: EventService().getEventsStream(),
      builder: (context, snapshot) {
        final events = snapshot.data ?? const <EventModel>[];
        final ongoing = events
            .where((event) => event.status == 'ONGOING')
            .toList();
        final published = events
            .where((event) => event.status == 'PUBLISHED')
            .toList();
        final completed = events
            .where((event) => event.status == 'COMPLETED')
            .length;
        final drafts = events
            .where((event) => event.status == 'DRAFT')
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _PaddockBar(ongoingCount: ongoing.length),
            const SizedBox(height: 14),
            const _WelcomeCard(),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text('RINGKASAN EKSEKUTIF', style: _Text.section),
                _RealtimeCaption(),
              ],
            ),
            const SizedBox(height: 8),
            StreamBuilder<Map<String, dynamic>>(
              stream: KasService().getFinancialSummaryStream(),
              builder: (context, cash) => _StatsGrid(
                ongoing: ongoing.length,
                published: published.length,
                completed: completed,
                balance: (cash.data?['totalSaldo'] as num?)?.toInt() ?? 0,
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Icon(
                  Icons.flag_circle,
                  color: _Colors.primaryContainer,
                  size: 19,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'AKSI CEPAT PRIORITAS KETUA',
                    style: _Text.section,
                  ),
                ),
                _Pill(text: '${drafts.length} TERTUNDA'),
              ],
            ),
            const SizedBox(height: 8),
            _PrioritySection(
              drafts: drafts,
              ongoing: ongoing,
              published: published,
              onTab: onTab,
            ),
            const SizedBox(height: 22),
            _CircuitSection(
              events: ongoing,
              onOpenTelemetry: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const RaceTimingScreen(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PaddockBar extends StatelessWidget {
  const _PaddockBar({required this.ongoingCount});
  final int ongoingCount;
  @override
  Widget build(BuildContext context) => _Panel(
    padding: 12,
    child: Row(
      children: [
        _LiveDot(isLive: ongoingCount > 0),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SINYAL TELEMETRI SIRKUIT', style: _Text.mutedSmall),
              Text(
                ongoingCount > 0
                    ? 'Paddock Pusat IMI Aktif'
                    : 'Paddock Siap Beroperasi',
                style: _Text.status,
              ),
            ],
          ),
        ),
        _Pill(text: ongoingCount > 0 ? 'KETUA UMUM • LIVE' : 'KETUA UMUM'),
      ],
    ),
  );
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.isLive});
  final bool isLive;
  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(
      color: isLive ? _Colors.tertiary : _Colors.muted,
      shape: BoxShape.circle,
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: _Colors.primaryFixed,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(text, style: _Text.role),
  );
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard();
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseAuth.instance.currentUser == null
        ? null
        : FirebaseFirestore.instance
              .collection('users')
              .doc(FirebaseAuth.instance.currentUser!.uid)
              .snapshots(),
    builder: (context, profileSnapshot) {
      final data = profileSnapshot.data?.data();
      final name = (data?['fullName'] as String?)?.trim().isNotEmpty == true
          ? (data!['fullName'] as String).trim()
          : FirebaseAuth.instance.currentUser?.displayName ??
                'Ketua Umum DragHub';
      final photoUrl =
          (data?['photoUrl'] ?? data?['profileImageUrl']) as String?;
      return Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [_ExecutiveShadows.soft],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -26,
              top: -30,
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: _Colors.primaryContainer.withValues(alpha: .045),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: _Colors.surfaceHigh,
                            foregroundImage:
                                photoUrl == null || photoUrl.isEmpty
                                ? null
                                : NetworkImage(photoUrl),
                            child: photoUrl == null || photoUrl.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 30,
                                    color: _Colors.primary,
                                  )
                                : null,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 13,
                              height: 13,
                              decoration: BoxDecoration(
                                color: _Colors.tertiary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('SELAMAT BERTUGAS,', style: _Text.mutedSmall),
                            SizedBox(height: 2),
                            Text(
                              name,
                              style: _Text.welcome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Ketua Umum Komunitas DragHub • Masa Bakti 2024–2026',
                              style: _Text.body,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: _Colors.canvas,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_user,
                          size: 17,
                          color: _Colors.primaryContainer,
                        ),
                        SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Otoritas Penuh Aktif',
                            style: _Text.label,
                          ),
                        ),
                        Icon(Icons.schedule, size: 15, color: _Colors.muted),
                        SizedBox(width: 5),
                        Text(
                          profileSnapshot.hasError
                              ? 'Profil tidak tersinkron'
                              : 'Profil tersinkron',
                          style: _Text.mutedSmall,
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
    },
  );
}

class _RealtimeCaption extends StatelessWidget {
  const _RealtimeCaption();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: _Colors.tertiary,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 5),
      const Text('Pembaruan Waktu Nyata', style: _Text.mutedSmall),
    ],
  );
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({
    required this.ongoing,
    required this.published,
    required this.completed,
    required this.balance,
  });
  final int ongoing, published, completed, balance;
  @override
  Widget build(BuildContext context) => GridView.count(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 2,
    crossAxisSpacing: 8,
    mainAxisSpacing: 8,
    childAspectRatio: 1.12,
    children: [
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, s) {
          final count =
              s.data?.docs
                  .where((doc) => (doc.data()['role'] ?? '') == 'anggota')
                  .length ??
              0;
          return _Kpi(
            icon: Icons.groups,
            value: '$count',
            label: 'Pembalap & Mekanik',
            detail: 'Lisensi Terverifikasi',
            color: _Colors.secondary,
            badge: 'ANGGOTA',
          );
        },
      ),
      _Kpi(
        icon: Icons.sports_motorsports,
        value: '$ongoing',
        label: 'Event Berlangsung',
        detail: '$published Terjadwal',
        color: _Colors.primaryContainer,
        badge: ongoing > 0 ? 'LIVE' : 'STANDBY',
      ),
      _Kpi(
        icon: Icons.emoji_events,
        value: '$completed',
        label: 'Event Selesai',
        detail: 'Arsip Event',
        color: _Colors.muted,
        badge: 'RESMI',
      ),
      _Kpi(
        icon: Icons.account_balance_wallet,
        value: _rupiah(balance),
        label: 'Kas Komunitas',
        detail: 'Terverifikasi Bendahara',
        color: _Colors.tertiary,
        badge: 'AUDIT OK',
      ),
    ],
  );
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.icon,
    required this.value,
    required this.label,
    required this.detail,
    required this.color,
    required this.badge,
  });
  final IconData icon;
  final String value, label, detail;
  final Color color;
  final String badge;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: _Colors.white,
      borderRadius: BorderRadius.circular(13),
      boxShadow: const [_ExecutiveShadows.soft],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            Flexible(
              child: _KpiBadge(label: badge, color: color),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: _Text.kpi),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: _Text.kpiLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              detail,
              style: _Text.kpiDetail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ],
    ),
  );
}

class _KpiBadge extends StatelessWidget {
  const _KpiBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final live = label == 'LIVE';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: live ? color : color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _Text.badge.copyWith(color: live ? Colors.white : color),
      ),
    );
  }
}

class _PrioritySection extends StatelessWidget {
  const _PrioritySection({
    required this.drafts,
    required this.ongoing,
    required this.published,
    required this.onTab,
  });
  final List<EventModel> drafts, ongoing, published;
  final ValueChanged<int> onTab;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      StreamBuilder<Map<String, dynamic>>(
        stream: KasService().getFinancialSummaryStream(),
        builder: (context, cash) {
          final balance = (cash.data?['totalSaldo'] as num?)?.toInt() ?? 0;
          return Column(
            children: [
              _PriorityTile(
                tone: _PriorityTone.amber,
                icon: Icons.assignment_late_outlined,
                title: '${drafts.length} Draft Event Menunggu Persetujuan',
                subtitle: drafts.isEmpty
                    ? 'Tidak ada draft yang menunggu otorisasi.'
                    : '${drafts.first.title} disusun Sekretaris Pengurus',
                detail: drafts.isEmpty
                    ? 'STATUS: TERKENDALI'
                    : 'Tinjau regulasi dan data event sebelum rilis',
                button: drafts.isEmpty ? 'Lihat Event' : 'Tinjau & Setujui',
                onTap: () => onTab(1),
              ),
              const SizedBox(height: 9),
              _PriorityTile(
                tone: _PriorityTone.blue,
                icon: Icons.toggle_on_outlined,
                title: 'Kontrol Status Event',
                subtitle: 'Kelola siklus event secara real-time',
                detail:
                    '${ongoing.length} berlangsung • ${published.length} menunggu start',
                button: 'Kontrol',
                onTap: () => onTab(1),
              ),
              const SizedBox(height: 9),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('event_registrations')
                    .where('scrutineeringStatus', isEqualTo: 'DISQUALIFIED')
                    .snapshots(),
                builder: (context, scrut) {
                  final count = scrut.data?.docs.length ?? 0;
                  return _PriorityTile(
                    tone: _PriorityTone.red,
                    icon: Icons.balance_outlined,
                    title: count == 0
                        ? 'Scrut Ulang & Keberatan Rider'
                        : '$count Permohonan Scrut Ulang',
                    subtitle: count == 0
                        ? 'Tidak ada rider yang menunggu pemeriksaan ulang'
                        : 'Rider terdiskualifikasi menunggu pemeriksaan ulang',
                    detail: scrut.hasError
                        ? 'Status antrean tidak dapat dimuat'
                        : 'Periksa ukuran piston dan log keputusan',
                    button: 'Buka Log',
                    onTap: () => onTab(3),
                  );
                },
              ),
              const SizedBox(height: 9),
              _PriorityTile(
                tone: _PriorityTone.neutral,
                icon: Icons.account_balance_wallet_outlined,
                title: 'Ringkasan Kas Komunitas',
                subtitle: _rupiah(balance),
                detail: 'Saldo tersinkron dari buku kas resmi',
                button: 'Laporan',
                onTap: () => onTab(2),
              ),
            ],
          );
        },
      ),
    ],
  );
}

enum _PriorityTone { amber, blue, red, neutral }

class _PriorityTile extends StatelessWidget {
  const _PriorityTile({
    required this.tone,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.button,
    required this.onTap,
  });

  final _PriorityTone tone;
  final IconData icon;
  final String title, subtitle, detail, button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (background, iconBackground, foreground) = switch (tone) {
      _PriorityTone.amber => (
        const Color(0xFFFFFBEB),
        const Color(0xFFFEF3C7),
        const Color(0xFF92400E),
      ),
      _PriorityTone.blue => (
        _Colors.white,
        const Color(0xFFCCE5FF),
        _Colors.secondary,
      ),
      _PriorityTone.red => (
        _Colors.white,
        _Colors.primaryFixed,
        _Colors.primaryContainer,
      ),
      _PriorityTone.neutral => (
        _Colors.white,
        _Colors.surfaceHigh,
        _Colors.onSurfaceVariant,
      ),
    };
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(icon, color: foreground, size: 21),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: _Text.priorityTitle.copyWith(
                            color: foreground,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: _Text.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      detail,
                      style: _Text.priorityDetail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: tone == _PriorityTone.amber
                          ? _Colors.primaryContainer
                          : _Colors.canvas,
                      foregroundColor: tone == _PriorityTone.amber
                          ? Colors.white
                          : _Colors.onSurface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(button, style: _Text.button),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircuitSection extends StatelessWidget {
  const _CircuitSection({required this.events, required this.onOpenTelemetry});
  final List<EventModel> events;
  final VoidCallback onOpenTelemetry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Icon(Icons.sensors, color: _Colors.tertiary, size: 19),
          const SizedBox(width: 6),
          const Expanded(
            child: Text('AKTIVITAS SIRKUIT TERKINI', style: _Text.section),
          ),
          if (events.isNotEmpty) const _CircuitLiveLabel(),
        ],
      ),
      const SizedBox(height: 8),
      if (events.isEmpty)
        const _Panel(
          child: Text(
            'Belum ada event yang sedang berlangsung.',
            style: _Text.body,
          ),
        ),
      ...events.map(
        (e) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _LiveEventCard(event: e, onOpenTelemetry: onOpenTelemetry),
        ),
      ),
    ],
  );
}

class _LiveEventCard extends StatelessWidget {
  const _LiveEventCard({required this.event, required this.onOpenTelemetry});

  final EventModel event;
  final VoidCallback onOpenTelemetry;

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<List<EventRegistrationModel>>(
    stream: TelemetryService().getEligibleRegistrationsStream(event.eventId),
    builder: (context, ridersSnapshot) {
      final riders = ridersSnapshot.data ?? const <EventRegistrationModel>[];
      return StreamBuilder<List<RaceResultModel>>(
        stream: TelemetryService().getResultsStream(event.eventId),
        builder: (context, resultSnapshot) {
          final results = resultSnapshot.data ?? const <RaceResultModel>[];
          final left = _laneResult(1, results, riders);
          final right = _laneResult(2, results, riders);
          return _Panel(
            padding: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _Pill(text: 'LIVE • ONGOING'),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '${event.className} • ${event.vehicleType}',
                        style: _Text.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text('Jarak: 201M', style: _Text.technicalData),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text(event.title, style: _Text.action)),
                    Text(
                      'Braket ${event.bracketSeconds.toStringAsFixed(1)}s',
                      style: _Text.technicalData,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _LaneResultCard(
                        lane: 1,
                        result: left.$1,
                        rider: left.$2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _LaneResultCard(
                        lane: 2,
                        result: right.$1,
                        rider: right.$2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onOpenTelemetry,
                    icon: const Icon(Icons.timer, size: 18),
                    label: const Text('Buka Pencatatan Hasil Waktu Balap'),
                  ),
                ),
                const SizedBox(height: 14),
                _PaddockAuditStream(event: event),
              ],
            ),
          );
        },
      );
    },
  );

  (RaceResultModel?, EventRegistrationModel?) _laneResult(
    int lane,
    List<RaceResultModel> results,
    List<EventRegistrationModel> riders,
  ) {
    final result = results.where((item) => item.lane == lane).firstOrNull;
    if (result == null) return (null, null);
    final rider = riders
        .where((item) => item.registrationId == result.registrationId)
        .firstOrNull;
    return (result, rider);
  }
}

class _LaneResultCard extends StatelessWidget {
  const _LaneResultCard({
    required this.lane,
    required this.result,
    required this.rider,
  });

  final int lane;
  final RaceResultModel? result;
  final EventRegistrationModel? rider;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: _Colors.canvas,
      borderRadius: BorderRadius.circular(9),
    ),
    child: result == null
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('LANE $lane', style: _Text.laneLabel),
              const SizedBox(height: 7),
              const Text('Belum ada hasil', style: _Text.mutedSmall),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('LANE $lane', style: _Text.laneLabel),
                  Text(
                    '#${rider?.assignedStartNumber ?? '-'}',
                    style: _Text.technicalData,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                rider?.riderName ?? 'Rider',
                style: _Text.laneRider,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                rider?.bikeName ?? 'Motor',
                style: _Text.mutedSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const Divider(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('ET:', style: _Text.mutedSmall),
                  Text(
                    '${result!.elapsedTime.toStringAsFixed(3)}s',
                    style: _Text.laneEt,
                  ),
                ],
              ),
              Text(
                'RT ${result!.reactionTime.toStringAsFixed(3)}s • Total ${result!.totalTime.toStringAsFixed(3)}s',
                style: _Text.mutedSmall,
              ),
              Text(result!.status.value, style: _Text.resultStatus),
            ],
          ),
  );
}

class _PaddockAuditStream extends StatelessWidget {
  const _PaddockAuditStream({required this.event});
  final EventModel event;

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('event_registrations')
        .where('eventId', isEqualTo: event.eventId)
        .snapshots(),
    builder: (context, snapshot) {
      final docs =
          (snapshot.data?.docs ?? const [])
              .where((doc) => doc.data()['measuredPistonMm'] != null)
              .toList()
            ..sort((a, b) {
              final aTime = a.data()['scrutineeredAt'];
              final bTime = b.data()['scrutineeredAt'];
              final aDate = aTime is Timestamp
                  ? aTime.toDate()
                  : DateTime(1970);
              final bDate = bTime is Timestamp
                  ? bTime.toDate()
                  : DateTime(1970);
              return bDate.compareTo(aDate);
            });
      final recent = docs.take(2).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 18),
          Row(
            children: [
              const Icon(
                Icons.fact_check_outlined,
                size: 15,
                color: _Colors.muted,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'LOG VERIFIKASI PADDOCK SCRUT',
                  style: _Text.auditHeading,
                ),
              ),
              if (snapshot.hasData)
                Text('${docs.length} CATATAN', style: _Text.mutedSmall),
            ],
          ),
          const SizedBox(height: 6),
          if (recent.isEmpty)
            const Text(
              'Belum ada hasil scrutineering pada event ini.',
              style: _Text.mutedSmall,
            )
          else
            ...recent.map((doc) {
              final data = doc.data();
              final passed = data['scrutineeringStatus'] == 'PASSED';
              final number = data['assignedStartNumber'] ?? '-';
              final riderName = data['riderName'] ?? 'Rider';
              final bike = data['bikeName'] ?? 'Motor';
              final measured = (data['measuredPistonMm'] as num?)?.toDouble();
              final limit = event.maxPistonDiameterMm;
              final when = data['scrutineeredAt'];
              final time = when is Timestamp
                  ? _timeAgo(when.toDate())
                  : 'Baru saja';
              return Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(
                  children: [
                    Icon(
                      passed ? Icons.check_circle : Icons.warning_amber,
                      size: 17,
                      color: passed ? _Colors.tertiary : _Colors.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#$number $bike',
                            style: _Text.auditTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '$riderName • ${measured?.toStringAsFixed(1) ?? '-'} mm / batas ${limit.toStringAsFixed(1)} mm',
                            style: _Text.mutedSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Text(time, style: _Text.mutedSmall),
                  ],
                ),
              );
            }),
        ],
      );
    },
  );
}

String _timeAgo(DateTime date) {
  final elapsed = DateTime.now().difference(date);
  if (elapsed.inMinutes < 1) return 'baru';
  if (elapsed.inHours < 1) return '${elapsed.inMinutes}m lalu';
  if (elapsed.inDays < 1) return '${elapsed.inHours}j lalu';
  return '${elapsed.inDays}h lalu';
}

class _CircuitLiveLabel extends StatelessWidget {
  const _CircuitLiveLabel();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 6,
        height: 6,
        decoration: const BoxDecoration(
          color: _Colors.tertiary,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 5),
      const Text('SINYAL GBT LIVE', style: _Text.live),
    ],
  );
}

class _FinanceView extends StatefulWidget {
  const _FinanceView();

  @override
  State<_FinanceView> createState() => _FinanceViewState();
}

class _FinanceViewState extends State<_FinanceView> {
  String _category = 'SEMUA';

  static const _categories = <String, String>{
    'SEMUA': 'Semua Kategori',
    'PENDAFTARAN_EVENT': 'Pendaftaran Event',
    'IURAN_ANGGOTA': 'Iuran Anggota',
    'SEWA_SIRKUIT': 'Sewa Sirkuit',
    'OPERASIONAL': 'Operasional',
  };

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>>(
      stream: KasService().getFinancialSummaryStream(),
      builder: (context, summarySnapshot) {
        final summary = summarySnapshot.data ?? const <String, dynamic>{};
        return StreamBuilder<List<KasModel>>(
          stream: KasService().getKasTransactionsStream(category: _category),
          builder: (context, transactionSnapshot) {
            final transactions = transactionSnapshot.data ?? const <KasModel>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                const _FinanceHeader(),
                const SizedBox(height: 12),
                _FinanceSummaryGrid(summary: summary),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Filter kategori mutasi',
                    prefixIcon: Icon(Icons.filter_list),
                  ),
                  items: _categories.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('RIWAYAT MUTASI KAS', style: _Text.section),
                    Text(
                      '${transactions.length} transaksi',
                      style: _Text.mutedSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (transactions.isEmpty)
                  const _Panel(
                    child: Text(
                      'Belum ada mutasi pada kategori ini.',
                      style: _Text.body,
                    ),
                  )
                else
                  ...transactions.map(
                    (transaction) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _FinanceTransactionTile(transaction: transaction),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _FinanceHeader extends StatelessWidget {
  const _FinanceHeader();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: const [
      Text('LAPORAN KEUANGAN KOMUNITAS', style: _Text.section),
      SizedBox(height: 4),
      Text(
        'Pantau saldo dan mutasi kas secara read-only dari buku kas resmi.',
        style: _Text.body,
      ),
    ],
  );
}

class _FinanceSummaryGrid extends StatelessWidget {
  const _FinanceSummaryGrid({required this.summary});
  final Map<String, dynamic> summary;

  @override
  Widget build(BuildContext context) => GridView.count(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 2,
    crossAxisSpacing: 8,
    mainAxisSpacing: 8,
    childAspectRatio: 1.35,
    children: [
      _Kpi(
        icon: Icons.account_balance_wallet,
        value: _rupiah((summary['totalSaldo'] as num?)?.toInt() ?? 0),
        label: 'Saldo Akhir',
        detail: 'Kas komunitas',
        color: _Colors.tertiary,
        badge: 'SALDO',
      ),
      _Kpi(
        icon: Icons.trending_up,
        value: _rupiah((summary['totalMasuk'] as num?)?.toInt() ?? 0),
        label: 'Total Pemasukan',
        detail: 'Seluruh kas masuk',
        color: _Colors.secondary,
        badge: 'MASUK',
      ),
      _Kpi(
        icon: Icons.trending_down,
        value: _rupiah((summary['totalKeluar'] as num?)?.toInt() ?? 0),
        label: 'Total Pengeluaran',
        detail: 'Seluruh kas keluar',
        color: _Colors.primaryContainer,
        badge: 'KELUAR',
      ),
      _Kpi(
        icon: Icons.receipt_long,
        value: '${summary['transactionCount'] ?? 0}',
        label: 'Total Mutasi',
        detail: 'Catatan terverifikasi',
        color: _Colors.muted,
        badge: 'TOTAL',
      ),
    ],
  );
}

class _FinanceTransactionTile extends StatelessWidget {
  const _FinanceTransactionTile({required this.transaction});
  final KasModel transaction;

  @override
  Widget build(BuildContext context) => _Panel(
    padding: 12,
    child: Row(
      children: [
        Icon(
          transaction.isMasuk ? Icons.south_west : Icons.north_east,
          color: transaction.isMasuk ? _Colors.tertiary : _Colors.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(transaction.title, style: _Text.action),
              Text(
                '${transaction.category} • ${transaction.recordedByName}',
                style: _Text.mutedSmall,
              ),
              Text(_date(transaction.transactionDate), style: _Text.mutedSmall),
            ],
          ),
        ),
        Text(
          transaction.formattedAmount,
          style: _Text.action.copyWith(
            color: transaction.isMasuk ? _Colors.tertiary : _Colors.primary,
          ),
        ),
      ],
    ),
  );
}

String _rupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

String _date(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.padding = 10});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: _Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [_ExecutiveShadows.soft],
    ),
    child: child,
  );
}

class _Colors {
  const _Colors._();
  static const surface = Color(0xFFF9F9FF);
  static const white = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFF0F3FF);
  static const surfaceHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const muted = Color(0xFF5C3F40);
  static const outlineVariant = Color(0xFFE5BDBE);
}

class _Text {
  const _Text._();
  static const section = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurface,
  );
  static const mutedSmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _Colors.onSurfaceVariant,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: _Colors.onSurface,
  );
  static const welcome = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurface,
  );
  static const body = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    color: _Colors.onSurfaceVariant,
  );
  static const label = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _Colors.onSurface,
  );
  static const role = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _Colors.primary,
  );
  static const technicalData = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurfaceVariant,
  );
  static const laneLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurfaceVariant,
  );
  static const laneRider = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurface,
  );
  static const laneEt = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: _Colors.primaryContainer,
  );
  static const resultStatus = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _Colors.tertiary,
  );
  static const auditHeading = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    letterSpacing: .3,
    color: _Colors.onSurfaceVariant,
  );
  static const auditTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurface,
  );
  static const live = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _Colors.tertiary,
  );
  static const badge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .2,
    fontWeight: FontWeight.w700,
  );
  static const kpiDetail = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    color: _Colors.outlineVariant,
  );
  static const priorityTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurface,
  );
  static const priorityDetail = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _Colors.onSurfaceVariant,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );
  static const nav = TextStyle(fontFamily: AppTheme.bodyFont, fontSize: 10);
  static const navSelected = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
  );
  static const kpi = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurface,
  );
  static const kpiLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _Colors.onSurfaceVariant,
  );
  static const action = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _Colors.onSurface,
  );
}

class _ExecutiveShadows {
  const _ExecutiveShadows._();
  static const soft = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const bottomNav = BoxShadow(
    color: Color(0x0D000000),
    blurRadius: 12,
    offset: Offset(0, -2),
  );
}
