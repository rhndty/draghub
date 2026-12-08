import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../services/attendance_service.dart';
import '../../../services/event_service.dart';
import '../../../services/scrut_service.dart';
import '../../../theme/app_theme.dart';

class SekretarisDashboardScreen extends StatelessWidget {
  const SekretarisDashboardScreen({
    super.key,
    required this.onOpenEvents,
    required this.onOpenAttendance,
    required this.onOpenScrut,
  });

  final VoidCallback onOpenEvents;
  final VoidCallback onOpenAttendance;
  final VoidCallback onOpenScrut;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EventModel>>(
      stream: EventService().getEventsStream(),
      builder: (context, snapshot) {
        final events = snapshot.data ?? const <EventModel>[];
        final drafts = events.where((item) => item.status == 'DRAFT').toList();
        final published = events
            .where((item) => item.status == 'PUBLISHED')
            .toList();
        final ongoingEvents = events
            .where((item) => item.status == 'ONGOING')
            .toList();
        final completedCount = events
            .where((item) => item.status == 'COMPLETED')
            .length;
        final activeEvent = ongoingEvents.firstOrNull;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: [
            const _OperationsStatusBar(),
            const SizedBox(height: 14),
            _SecretaryWelcomeCard(
              name: 'Sekretaris DragHub',
              eventCount: events.length,
            ),
            const SizedBox(height: 20),
            const _DashboardSectionTitle(
              icon: Icons.dashboard_customize_outlined,
              title: 'RINGKASAN OPERASIONAL',
              trailing: 'UPDATE LANGSUNG',
            ),
            const SizedBox(height: 9),
            _OverviewGrid(
              drafts: drafts.length,
              published: published.length,
              ongoing: ongoingEvents.length,
              completed: completedCount,
            ),
            const SizedBox(height: 22),
            const _DashboardSectionTitle(
              icon: Icons.assignment_turned_in_outlined,
              title: 'PRIORITAS SEKRETARIAT',
              trailing: 'OPERASIONAL',
            ),
            const SizedBox(height: 9),
            _PriorityActions(
              drafts: drafts,
              activeEvent: activeEvent,
              onOpenEvents: onOpenEvents,
              onOpenAttendance: onOpenAttendance,
              onOpenScrut: onOpenScrut,
            ),
            const SizedBox(height: 22),
            _ActiveEventSection(
              events: ongoingEvents,
              onOpenAttendance: onOpenAttendance,
              onOpenScrut: onOpenScrut,
            ),
            if (snapshot.hasError) ...[
              const SizedBox(height: 12),
              const _InlineError(message: 'Data event belum dapat dimuat.'),
            ],
            if (snapshot.connectionState == ConnectionState.waiting &&
                snapshot.data == null) ...[
              const SizedBox(height: 12),
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: CircularProgressIndicator(),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _OperationsStatusBar extends StatelessWidget {
  const _OperationsStatusBar();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: _SecretaryColors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [_SecretaryShadows.soft],
    ),
    child: const Row(
      children: [
        _OnlineIndicator(),
        SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('PUSAT OPERASIONAL PADDOCK', style: _SecretaryText.overline),
              SizedBox(height: 2),
              Text('Sekretariat DragHub Aktif', style: _SecretaryText.status),
            ],
          ),
        ),
        _SecretaryBadge(label: 'SEKRETARIS'),
      ],
    ),
  );
}

class _OnlineIndicator extends StatelessWidget {
  const _OnlineIndicator();

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: const BoxDecoration(
      color: _SecretaryColors.tertiary,
      shape: BoxShape.circle,
    ),
  );
}

class _SecretaryBadge extends StatelessWidget {
  const _SecretaryBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: _SecretaryColors.primaryFixed,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(label, style: _SecretaryText.badge),
  );
}

class _SecretaryWelcomeCard extends StatelessWidget {
  const _SecretaryWelcomeCard({required this.name, required this.eventCount});
  final String name;
  final int eventCount;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _SecretaryColors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [_SecretaryShadows.soft],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                const CircleAvatar(
                  radius: 27,
                  backgroundColor: _SecretaryColors.surfaceHigh,
                  child: Icon(
                    Icons.edit_note,
                    color: _SecretaryColors.primary,
                    size: 29,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: _SecretaryColors.tertiary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _SecretaryColors.white,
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
                  const Text(
                    'SELAMAT BERTUGAS,',
                    style: _SecretaryText.overline,
                  ),
                  const SizedBox(height: 2),
                  Text(name, style: _SecretaryText.welcome),
                  const SizedBox(height: 3),
                  const Text(
                    'Kelola administrasi event, kehadiran, dan scrutineering.',
                    style: _SecretaryText.body,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: _SecretaryColors.canvas,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 17,
                color: _SecretaryColors.primaryContainer,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Otorisasi Operasional Aktif',
                  style: _SecretaryText.metaStrong,
                ),
              ),
              const Icon(
                Icons.event_available_outlined,
                size: 16,
                color: _SecretaryColors.muted,
              ),
              const SizedBox(width: 5),
              Text('$eventCount event', style: _SecretaryText.smallMuted),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DashboardSectionTitle extends StatelessWidget {
  const _DashboardSectionTitle({
    required this.icon,
    required this.title,
    required this.trailing,
  });
  final IconData icon;
  final String title, trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 19, color: _SecretaryColors.primaryContainer),
      const SizedBox(width: 6),
      Expanded(child: Text(title, style: _SecretaryText.section)),
      Text(trailing, style: _SecretaryText.smallMuted),
    ],
  );
}

class _OverviewGrid extends StatelessWidget {
  const _OverviewGrid({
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
    crossAxisSpacing: 9,
    mainAxisSpacing: 9,
    childAspectRatio: 1.27,
    children: [
      _OverviewMetric(
        icon: Icons.edit_calendar_outlined,
        value: '$drafts',
        label: 'Draft Event',
        detail: 'Menunggu proses',
        color: _SecretaryColors.secondary,
        badge: 'DRAFT',
      ),
      _OverviewMetric(
        icon: Icons.event_available_outlined,
        value: '$published',
        label: 'Siap Digelar',
        detail: 'Telah dipublikasikan',
        color: _SecretaryColors.primaryContainer,
        badge: 'PUBLISHED',
      ),
      _OverviewMetric(
        icon: Icons.sensors_outlined,
        value: '$ongoing',
        label: 'Event Berlangsung',
        detail: 'Operasional aktif',
        color: _SecretaryColors.tertiary,
        badge: ongoing > 0 ? 'LIVE' : 'STANDBY',
      ),
      _OverviewMetric(
        icon: Icons.emoji_events_outlined,
        value: '$completed',
        label: 'Event Selesai',
        detail: 'Arsip resmi',
        color: _SecretaryColors.muted,
        badge: 'ARSIP',
      ),
    ],
  );
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.detail,
    required this.color,
    required this.badge,
  });
  final IconData icon;
  final String value, label, detail, badge;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _SecretaryColors.white,
      borderRadius: BorderRadius.circular(13),
      boxShadow: const [_SecretaryShadows.soft],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 31,
              height: 31,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: _SecretaryText.badge.copyWith(color: color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: _SecretaryText.metric),
            Text(
              label,
              style: _SecretaryText.metricLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              detail,
              style: _SecretaryText.smallMuted,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ],
    ),
  );
}

class _PriorityActions extends StatelessWidget {
  const _PriorityActions({
    required this.drafts,
    required this.activeEvent,
    required this.onOpenEvents,
    required this.onOpenAttendance,
    required this.onOpenScrut,
  });
  final List<EventModel> drafts;
  final EventModel? activeEvent;
  final VoidCallback onOpenEvents, onOpenAttendance, onOpenScrut;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _PriorityCard(
        tone: _PriorityTone.amber,
        icon: Icons.assignment_late_outlined,
        title: drafts.isEmpty
            ? 'Tidak ada draft menunggu'
            : '${drafts.length} Draft Event Menunggu Proses',
        subtitle: drafts.isEmpty
            ? 'Semua pengajuan event telah ditangani.'
            : drafts.first.title,
        action: 'Kelola Event',
        onTap: onOpenEvents,
      ),
      const SizedBox(height: 9),
      _PriorityCard(
        tone: _PriorityTone.blue,
        icon: Icons.qr_code_scanner,
        title: 'Verifikasi Kehadiran Paddock',
        subtitle: activeEvent?.title ?? 'Aktif setelah event dimulai',
        action: 'Buka Absensi',
        onTap: onOpenAttendance,
      ),
      const SizedBox(height: 9),
      _PriorityCard(
        tone: _PriorityTone.red,
        icon: Icons.straighten,
        title: 'Meja Scrutineering',
        subtitle: activeEvent?.title ?? 'Pemeriksaan aktif saat event ONGOING',
        action: 'Buka Scrut',
        onTap: onOpenScrut,
      ),
    ],
  );
}

enum _PriorityTone { amber, blue, red }

class _PriorityCard extends StatelessWidget {
  const _PriorityCard({
    required this.tone,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
  });
  final _PriorityTone tone;
  final IconData icon;
  final String title, subtitle, action;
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
        _SecretaryColors.white,
        _SecretaryColors.secondaryFixed,
        _SecretaryColors.secondary,
      ),
      _PriorityTone.red => (
        _SecretaryColors.white,
        _SecretaryColors.primaryFixed,
        _SecretaryColors.primaryContainer,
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
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: foreground),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: _SecretaryText.priorityTitle.copyWith(
                        color: foreground,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: _SecretaryText.body,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: foreground),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveEventSection extends StatelessWidget {
  const _ActiveEventSection({
    required this.events,
    required this.onOpenAttendance,
    required this.onOpenScrut,
  });
  final List<EventModel> events;
  final VoidCallback onOpenAttendance, onOpenScrut;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const Icon(
            Icons.sensors_outlined,
            color: _SecretaryColors.tertiary,
            size: 19,
          ),
          const SizedBox(width: 6),
          const Expanded(
            child: Text('AKTIVITAS PADDOCK', style: _SecretaryText.section),
          ),
          if (events.isNotEmpty) const _SecretaryLiveTag(),
        ],
      ),
      const SizedBox(height: 9),
      if (events.isEmpty)
        const _EmptyActiveEvent()
      else
        ...events.map(
          (event) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ActiveEventCard(
              event: event,
              onOpenAttendance: onOpenAttendance,
              onOpenScrut: onOpenScrut,
            ),
          ),
        ),
    ],
  );
}

class _ActiveEventCard extends StatelessWidget {
  const _ActiveEventCard({
    required this.event,
    required this.onOpenAttendance,
    required this.onOpenScrut,
  });
  final EventModel event;
  final VoidCallback onOpenAttendance, onOpenScrut;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: _SecretaryColors.white,
      borderRadius: BorderRadius.circular(13),
      boxShadow: const [_SecretaryShadows.soft],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _SecretaryBadge(label: 'ONGOING'),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                '${event.className} • ${event.vehicleType}',
                style: _SecretaryText.metaStrong,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${event.bracketSeconds.toStringAsFixed(1)}s',
              style: _SecretaryText.technical,
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(event.title, style: _SecretaryText.eventTitle),
        const SizedBox(height: 3),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 15,
              color: _SecretaryColors.muted,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                event.location,
                style: _SecretaryText.smallMuted,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${event.registeredCount}/${event.quota} RIDER',
              style: _SecretaryText.technicalSmall,
            ),
          ],
        ),
        const SizedBox(height: 11),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: AttendanceService().getPaidRegistrationsStream(event.eventId),
          builder: (context, attendance) {
            final list = attendance.data ?? const <Map<String, dynamic>>[];
            final present = list
                .where((item) => item['attendanceStatus'] == 'PRESENT')
                .length;
            return _OperationalProgress(
              title: 'Kehadiran Paddock',
              value: '$present/${list.length}',
              progress: list.isEmpty ? 0 : present / list.length,
              color: _SecretaryColors.secondary,
            );
          },
        ),
        const SizedBox(height: 9),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: ScrutService().getScrutQueueStream(event.eventId),
          builder: (context, scrut) {
            final list = scrut.data ?? const <Map<String, dynamic>>[];
            final done = list
                .where((item) => item['scrutineeringStatus'] != 'PENDING')
                .length;
            return _OperationalProgress(
              title: 'Scrutineering',
              value: '$done/${list.length}',
              progress: list.isEmpty ? 0 : done / list.length,
              color: _SecretaryColors.tertiary,
            );
          },
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenAttendance,
                icon: const Icon(Icons.qr_code_scanner, size: 17),
                label: const Text('Absensi'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: onOpenScrut,
                icon: const Icon(Icons.straighten, size: 17),
                label: const Text('Meja Scrut'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _OperationalProgress extends StatelessWidget {
  const _OperationalProgress({
    required this.title,
    required this.value,
    required this.progress,
    required this.color,
  });
  final String title, value;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(child: Text(title, style: _SecretaryText.smallMuted)),
          Text(value, style: _SecretaryText.technicalSmall),
        ],
      ),
      const SizedBox(height: 5),
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: progress,
          minHeight: 6,
          color: color,
          backgroundColor: _SecretaryColors.canvas,
        ),
      ),
    ],
  );
}

class _SecretaryLiveTag extends StatelessWidget {
  const _SecretaryLiveTag();

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 7, color: _SecretaryColors.tertiary),
      SizedBox(width: 5),
      Text('PADDOCK LIVE', style: _SecretaryText.live),
    ],
  );
}

class _EmptyActiveEvent extends StatelessWidget {
  const _EmptyActiveEvent();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _SecretaryColors.canvas,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      children: [
        Icon(Icons.event_busy_outlined, color: _SecretaryColors.muted),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'Belum ada event ONGOING. Absensi dan scrutineering aktif setelah event dimulai.',
            style: _SecretaryText.body,
          ),
        ),
      ],
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1F0),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline, color: _SecretaryColors.error),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: _SecretaryText.body)),
      ],
    ),
  );
}

class _SecretaryColors {
  const _SecretaryColors._();
  static const white = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFF0F3FF);
  static const surfaceHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const tertiary = Color(0xFF006847);
  static const muted = Color(0xFF5C3F40);
  static const onSurface = Color(0xFF111C2D);
  static const error = Color(0xFFBA1A1A);
}

class _SecretaryText {
  const _SecretaryText._();
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .35,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.muted,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: _SecretaryColors.onSurface,
  );
  static const badge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .2,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.primary,
  );
  static const welcome = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 19,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.onSurface,
  );
  static const body = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 1.35,
    color: _SecretaryColors.muted,
  );
  static const metaStrong = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.onSurface,
  );
  static const section = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.onSurface,
  );
  static const metric = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 31,
    height: 1.05,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.onSurface,
  );
  static const metricLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _SecretaryColors.onSurface,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _SecretaryColors.muted,
  );
  static const priorityTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.onSurface,
  );
  static const eventTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.onSurface,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.onSurface,
  );
  static const technicalSmall = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.muted,
  );
  static const live = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _SecretaryColors.tertiary,
  );
}

class _SecretaryShadows {
  const _SecretaryShadows._();
  static const soft = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 5,
    offset: Offset(0, 2),
  );
}
