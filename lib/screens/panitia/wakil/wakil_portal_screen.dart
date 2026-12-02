import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../models/user_model.dart';
import '../../../services/event_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/drag_hub_bottom_nav.dart';
import '../../../widgets/drag_hub_role_header.dart';
import '../shared/event_control_screen.dart';
import '../shared/race_timing_screen.dart';
import '../shared/scrut_screen.dart';

class WakilPortalScreen extends StatefulWidget {
  const WakilPortalScreen({super.key});

  @override
  State<WakilPortalScreen> createState() => _WakilPortalScreenState();
}

class _WakilPortalScreenState extends State<WakilPortalScreen> {
  int _index = 0;

  static const _items = <DragHubNavItem>[
    DragHubNavItem(
      label: 'Ringkasan',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    DragHubNavItem(
      label: 'Event',
      icon: Icons.flag_outlined,
      selectedIcon: Icons.flag,
    ),
    DragHubNavItem(
      label: 'Race Timing',
      icon: Icons.timer_outlined,
      selectedIcon: Icons.timer,
    ),
    DragHubNavItem(
      label: 'Scrut Ulang',
      icon: Icons.gavel_outlined,
      selectedIcon: Icons.gavel,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _WakilOverview(
        onEvent: () => setState(() => _index = 1),
        onTiming: () => setState(() => _index = 2),
        onScrut: () => setState(() => _index = 3),
      ),
      EventControlScreen(onOpenTelemetry: () => setState(() => _index = 2)),
      const RaceTimingScreen(),
      const ScrutScreen(),
    ];

    return Scaffold(
      backgroundColor: _WakilColors.surface,
      body: Column(
        children: [
          DragHubRoleHeader(
            title: _headerTitle,
            subtitle: _headerSubtitle,
            roleLabel: 'WAKIL KETUA',
            icon: Icons.sports_score,
            onBack: _index == 0 ? null : () => setState(() => _index = 0),
            onLogout: () => FirebaseAuth.instance.signOut(),
          ),
          Expanded(
            child: IndexedStack(index: _index, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: DragHubBottomNav(
        role: UserRole.vicePresident,
        roleItems: {UserRole.vicePresident: _items},
        currentIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
      ),
    );
  }

  String get _headerTitle => switch (_index) {
    0 => 'Ringkasan Wakil Ketua',
    1 => 'Event Approval & Control',
    2 => 'Race Timing Manual',
    _ => 'Scrut Ulang & Log DQ',
  };

  String get _headerSubtitle => switch (_index) {
    0 => 'DRAGHUB EXECUTIVE CONTROL • RACE OPERATIONS',
    1 => 'EKSEKUSI & VERIFIKASI RESMI',
    2 => 'PENCATATAN HASIL WAKTU BALAP',
    _ => 'AUDIT REGULASI & KEBERATAN RIDER',
  };
}

class _WakilOverview extends StatelessWidget {
  const _WakilOverview({
    required this.onEvent,
    required this.onTiming,
    required this.onScrut,
  });
  final VoidCallback onEvent, onTiming, onScrut;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<EventModel>>(
    stream: EventService().getEventsStream(),
    builder: (context, snapshot) {
      final events = snapshot.data ?? const <EventModel>[];
      final ongoing = events
          .where((event) => event.status == 'ONGOING')
          .toList();
      final published = events
          .where((event) => event.status == 'PUBLISHED')
          .length;
      final drafts = events.where((event) => event.status == 'DRAFT').length;
      final completed = events
          .where((event) => event.status == 'COMPLETED')
          .length;
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const _WakilStatusBar(),
          const SizedBox(height: 14),
          const _WakilWelcomeCard(),
          const SizedBox(height: 20),
          const _WakilSectionTitle(
            title: 'RINGKASAN OPERASIONAL',
            trailing: 'REALTIME',
          ),
          const SizedBox(height: 8),
          _WakilKpiGrid(
            drafts: drafts,
            published: published,
            ongoing: ongoing.length,
            completed: completed,
          ),
          const SizedBox(height: 22),
          const _WakilSectionTitle(
            title: 'AKSI PRIORITAS WAKIL',
            trailing: 'RACE CONTROL',
          ),
          const SizedBox(height: 8),
          _WakilAction(
            icon: Icons.toggle_on_outlined,
            title: 'Kontrol Status Event',
            subtitle: '$ongoing event berlangsung • $published siap dimulai',
            onTap: onEvent,
          ),
          const SizedBox(height: 9),
          _WakilAction(
            icon: Icons.timer_outlined,
            title: 'Pencatatan Hasil Waktu Balap',
            subtitle: 'Input RT/ET manual untuk lane aktif',
            onTap: onTiming,
          ),
          const SizedBox(height: 9),
          _WakilAction(
            icon: Icons.gavel_outlined,
            title: 'Scrut Ulang & Keberatan Rider',
            subtitle: 'Periksa ulang piston dan log DQ resmi',
            onTap: onScrut,
          ),
          const SizedBox(height: 22),
          _WakilActiveEvents(events: ongoing, onTiming: onTiming),
        ],
      );
    },
  );
}

class _WakilStatusBar extends StatelessWidget {
  const _WakilStatusBar();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: _WakilColors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [_WakilShadows.soft],
    ),
    child: Row(
      children: [
        Icon(Icons.circle, size: 9, color: _WakilColors.tertiary),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('RACE OPERATIONS CONTROL', style: _WakilText.overline),
              Text('Paddock Pusat IMI Aktif', style: _WakilText.status),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: _WakilColors.primaryFixed,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text('WAKIL KETUA', style: _WakilText.badge),
        ),
      ],
    ),
  );
}

class _WakilWelcomeCard extends StatelessWidget {
  const _WakilWelcomeCard();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _WakilColors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [_WakilShadows.soft],
    ),
    child: Row(
      children: [
        const CircleAvatar(
          radius: 27,
          backgroundColor: _WakilColors.surfaceHigh,
          child: Icon(
            Icons.shield_outlined,
            color: _WakilColors.primary,
            size: 29,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('OTORITAS OPERASIONAL', style: _WakilText.overline),
              SizedBox(height: 3),
              Text('Wakil Ketua DragHub', style: _WakilText.welcome),
              SizedBox(height: 3),
              Text(
                'Mendampingi Ketua mengawal siklus event dan integritas hasil balap.',
                style: _WakilText.body,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _WakilSectionTitle extends StatelessWidget {
  const _WakilSectionTitle({required this.title, required this.trailing});
  final String title, trailing;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(
        Icons.flag_circle,
        size: 19,
        color: _WakilColors.primaryContainer,
      ),
      const SizedBox(width: 6),
      Expanded(child: Text(title, style: _WakilText.section)),
      Text(trailing, style: _WakilText.smallMuted),
    ],
  );
}

class _WakilKpiGrid extends StatelessWidget {
  const _WakilKpiGrid({
    required this.drafts,
    required this.published,
    required this.ongoing,
    required this.completed,
  });
  final int drafts, published, ongoing, completed;
  @override
  Widget build(BuildContext context) => GridView.count(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 2,
    crossAxisSpacing: 8,
    mainAxisSpacing: 8,
    childAspectRatio: 1.2,
    children: [
      _WakilKpi(
        icon: Icons.assignment_late_outlined,
        value: '$drafts',
        label: 'Draft Event',
        detail: 'Menunggu approval',
        color: _WakilColors.secondary,
      ),
      _WakilKpi(
        icon: Icons.sports_motorsports_outlined,
        value: '$ongoing',
        label: 'Sedang Berlangsung',
        detail: '$published siap start',
        color: _WakilColors.primaryContainer,
      ),
      _WakilKpi(
        icon: Icons.timer_outlined,
        value: '$ongoing',
        label: 'Race Control',
        detail: 'Event aktif',
        color: _WakilColors.tertiary,
      ),
      _WakilKpi(
        icon: Icons.emoji_events_outlined,
        value: '$completed',
        label: 'Event Selesai',
        detail: 'Arsip resmi',
        color: _WakilColors.muted,
      ),
    ],
  );
}

class _WakilKpi extends StatelessWidget {
  const _WakilKpi({
    required this.icon,
    required this.value,
    required this.label,
    required this.detail,
    required this.color,
  });
  final IconData icon;
  final String value, label, detail;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _WakilColors.white,
      borderRadius: BorderRadius.circular(13),
      boxShadow: const [_WakilShadows.soft],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: _WakilText.metric),
            Text(
              label,
              style: _WakilText.metricLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              detail,
              style: _WakilText.smallMuted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ],
    ),
  );
}

class _WakilAction extends StatelessWidget {
  const _WakilAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: _WakilColors.white,
    borderRadius: BorderRadius.circular(13),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _WakilColors.canvas,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: _WakilColors.primaryContainer),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _WakilText.action),
                  Text(
                    subtitle,
                    style: _WakilText.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _WakilColors.muted),
          ],
        ),
      ),
    ),
  );
}

class _WakilActiveEvents extends StatelessWidget {
  const _WakilActiveEvents({required this.events, required this.onTiming});
  final List<EventModel> events;
  final VoidCallback onTiming;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _WakilSectionTitle(
        title: 'AKTIVITAS SIRKUIT TERKINI',
        trailing: 'PADDOCK LIVE',
      ),
      const SizedBox(height: 8),
      if (events.isEmpty)
        const Text('Belum ada event ONGOING.', style: _WakilText.body)
      else
        ...events.map(
          (event) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _WakilColors.white,
                borderRadius: BorderRadius.circular(13),
                boxShadow: const [_WakilShadows.soft],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _WakilColors.primaryFixed,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text('ONGOING', style: _WakilText.badge),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          event.title,
                          style: _WakilText.action,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${event.registeredCount}/${event.quota}',
                        style: _WakilText.technical,
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(event.location, style: _WakilText.body),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: onTiming,
                      icon: const Icon(Icons.timer_outlined),
                      label: const Text('Buka Race Timing'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

class _WakilColors {
  const _WakilColors._();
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
  static const muted = Color(0xFF5C3F40);
}

class _WakilText {
  const _WakilText._();
  static const badge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _WakilColors.primary,
  );
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .35,
    fontWeight: FontWeight.w700,
    color: _WakilColors.muted,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: _WakilColors.onSurface,
  );
  static const welcome = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: _WakilColors.onSurface,
  );
  static const body = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    color: _WakilColors.muted,
  );
  static const section = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _WakilColors.onSurface,
  );
  static const metric = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 31,
    fontWeight: FontWeight.w700,
    color: _WakilColors.onSurface,
  );
  static const metricLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _WakilColors.onSurface,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _WakilColors.muted,
  );
  static const action = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: _WakilColors.onSurface,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: _WakilColors.onSurface,
  );
}

class _WakilShadows {
  const _WakilShadows._();
  static const soft = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 5,
    offset: Offset(0, 2),
  );
}
