import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../services/event_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/status_badge.dart';
import 'event_draft_form_screen.dart';

class SekretarisEventScreen extends StatefulWidget {
  const SekretarisEventScreen({super.key});

  @override
  State<SekretarisEventScreen> createState() => _SekretarisEventScreenState();
}

class _SekretarisEventScreenState extends State<SekretarisEventScreen> {
  String _filter = 'ALL';

  static const _filters = <String, String>{
    'ALL': 'Semua',
    'DRAFT': 'Draft',
    'PUBLISHED': 'Published',
    'ONGOING': 'Berlangsung',
    'COMPLETED': 'Selesai',
  };

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: _EventPageHeader(onCreate: () => _openForm(context)),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Row(
          children: _filters.entries.map((entry) {
            final selected = _filter == entry.key;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _StatusFilterChip(
                label: entry.value,
                selected: selected,
                onTap: () => setState(() => _filter = entry.key),
              ),
            );
          }).toList(),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<EventModel>>(
          stream: EventService().getEventsStream(status: _filter),
          builder: (context, snapshot) {
            final events = snapshot.data ?? const <EventModel>[];
            if (snapshot.connectionState == ConnectionState.waiting &&
                events.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _EventErrorState(onRetry: () => setState(() {}));
            }
            if (events.isEmpty) {
              return _EventEmptyState(
                filter: _filter,
                onCreate: () => _openForm(context),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 7, 16, 28),
              itemCount: events.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final event = events[index];
                return _EventCard(
                  event: event,
                  onEdit: event.status == 'DRAFT'
                      ? () => _openForm(context, event: event)
                      : null,
                );
              },
            );
          },
        ),
      ),
    ],
  );

  Future<void> _openForm(BuildContext context, {EventModel? event}) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EventDraftFormScreen(event: event),
      ),
    );
  }
}

class _EventPageHeader extends StatelessWidget {
  const _EventPageHeader({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ADMINISTRASI EVENT', style: _EventText.overline),
            const SizedBox(height: 3),
            const Text('Kelola Event', style: _EventText.title),
            const SizedBox(height: 2),
            const Text(
              'Susun draft dan pantau siklus event komunitas.',
              style: _EventText.body,
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      FilledButton.icon(
        onPressed: onCreate,
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Buat Draft'),
        style: FilledButton.styleFrom(
          backgroundColor: _EventColors.primaryContainer,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          textStyle: _EventText.button,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    ],
  );
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? _EventColors.primaryContainer : _EventColors.white,
    borderRadius: BorderRadius.circular(999),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: selected ? null : const [_EventShadows.small],
        ),
        child: Text(
          label,
          style: _EventText.filter.copyWith(
            color: selected ? Colors.white : _EventColors.muted,
          ),
        ),
      ),
    ),
  );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.onEdit});
  final EventModel event;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final isDraft = event.status == 'DRAFT';
    final isOngoing = event.status == 'ONGOING';
    final remaining = event.remainingQuota;
    final quotaProgress = event.quota <= 0
        ? 0.0
        : (event.registeredCount / event.quota).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _EventColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [_EventShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.className.isEmpty
                          ? 'DRAG RACE OFFICIAL HEAT'
                          : event.className.toUpperCase(),
                      style: _EventText.overline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(event.title, style: _EventText.cardTitle),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: event.status, compact: true),
            ],
          ),
          const SizedBox(height: 12),
          _EventMetaPanel(event: event),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: _EventMetric(
                  label: 'BIAYA REGISTRASI',
                  value: _rupiah(event.registrationFee),
                  detail: 'per pembalap',
                  icon: Icons.payments_outlined,
                  valueColor: _EventColors.primaryContainer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _EventMetric(
                  label: 'SLOT TERSISA',
                  value: '$remaining / ${event.quota}',
                  detail: '${event.registeredCount} terisi',
                  icon: Icons.groups_outlined,
                  valueColor: remaining == 0
                      ? _EventColors.error
                      : _EventColors.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _QuotaProgress(progress: quotaProgress, remaining: remaining),
          const SizedBox(height: 12),
          Row(
            children: const [
              Expanded(
                child: Text(
                  'REGULASI KELAS TUNGGAL',
                  style: _EventText.regulationHeading,
                ),
              ),
              Text('KETENTUAN EVENT', style: _EventText.smallMuted),
            ],
          ),
          const SizedBox(height: 7),
          _RegulationPanel(event: event),
          const SizedBox(height: 12),
          _EventLifecycleStepper(status: event.status),
          if (isDraft) ...[
            const SizedBox(height: 11),
            _DraftInfoBanner(event: event),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Lanjutkan & Edit Draft'),
                style: FilledButton.styleFrom(
                  backgroundColor: _EventColors.primaryContainer,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 46),
                  textStyle: _EventText.button,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ] else if (isOngoing) ...[
            const SizedBox(height: 10),
            const _EventInfoBanner(
              icon: Icons.sensors_outlined,
              color: _EventColors.tertiary,
              text: 'Event sedang berlangsung. Kehadiran dan scrutineering tersedia dari tab operasional.',
            ),
          ],
        ],
      ),
    );
  }
}

class _EventMetaPanel extends StatelessWidget {
  const _EventMetaPanel({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: _EventColors.canvas,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        _EventMetaRow(
          icon: Icons.calendar_today_outlined,
          color: _EventColors.primaryContainer,
          label: 'JADWAL EVENT',
          value: _formatEventDate(event.eventDate),
        ),
        const SizedBox(height: 9),
        _EventMetaRow(
          icon: Icons.location_on_outlined,
          color: _EventColors.secondary,
          label: 'ARENA KOMPETISI',
          value: event.location,
          trailing: '201M',
        ),
      ],
    ),
  );
}

class _EventMetaRow extends StatelessWidget {
  const _EventMetaRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.trailing,
  });
  final IconData icon;
  final Color color;
  final String label, value;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 31,
        height: 31,
        decoration: const BoxDecoration(
          color: _EventColors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: color),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: _EventText.metaLabel),
            Text(
              value,
              style: _EventText.metaValue,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      if (trailing != null) Text(trailing!, style: _EventText.technicalSmall),
    ],
  );
}

class _EventMetric extends StatelessWidget {
  const _EventMetric({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.valueColor,
  });
  final String label, value, detail;
  final IconData icon;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _EventColors.canvas,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: _EventText.metaLabel)),
            Icon(icon, size: 16, color: valueColor),
          ],
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: _EventText.metric.copyWith(color: valueColor),
          ),
        ),
        const SizedBox(height: 2),
        Text(detail, style: _EventText.smallMuted),
      ],
    ),
  );
}

class _QuotaProgress extends StatelessWidget {
  const _QuotaProgress({required this.progress, required this.remaining});
  final double progress;
  final int remaining;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: LinearProgressIndicator(
          value: progress,
          minHeight: 5,
          color: remaining == 0
              ? _EventColors.error
              : _EventColors.primaryContainer,
          backgroundColor: _EventColors.surfaceHigh,
        ),
      ),
      const SizedBox(height: 4),
      Row(
        children: [
          const Expanded(
            child: Text('Kapasitas pendaftaran', style: _EventText.smallMuted),
          ),
          Text(
            remaining == 0 ? 'KUOTA PENUH' : '$remaining SLOT TERSEDIA',
            style: _EventText.quotaStatus.copyWith(
              color: remaining == 0
                  ? _EventColors.error
                  : _EventColors.tertiary,
            ),
          ),
        ],
      ),
    ],
  );
}

class _RegulationPanel extends StatelessWidget {
  const _RegulationPanel({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: _EventColors.canvas,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      children: [
        Expanded(
          child: _RegulationCell(
            label: 'Tipe Unit',
            value: event.vehicleType == 'MATIC' ? 'Matic' : 'Kopling',
            detail: event.vehicleType == 'MATIC' ? 'Automatic 4T' : 'Manual 4T',
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: _RegulationCell(
            label: 'Batas Piston',
            value: '${event.maxPistonDiameterMm.toStringAsFixed(1)} mm',
            detail: 'Batas Regulasi',
          ),
        ),
        const SizedBox(width: 5),
        Expanded(
          child: _RegulationCell(
            label: 'Braket Waktu',
            value: '${event.bracketSeconds.toStringAsFixed(1)} dtk',
            detail: 'Indeks event',
            accent: true,
          ),
        ),
      ],
    ),
  );
}

class _RegulationCell extends StatelessWidget {
  const _RegulationCell({
    required this.label,
    required this.value,
    required this.detail,
    this.accent = false,
  });
  final String label, value, detail;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
    decoration: BoxDecoration(
      color: _EventColors.white,
      borderRadius: BorderRadius.circular(7),
      boxShadow: const [_EventShadows.small],
    ),
    child: Column(
      children: [
        Text(
          label,
          style: _EventText.regulationLabel,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: _EventText.technical.copyWith(
              color: accent
                  ? _EventColors.primaryContainer
                  : _EventColors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          style: _EventText.regulationDetail.copyWith(
            color: accent
                ? _EventColors.primaryContainer
                : _EventColors.tertiary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _EventLifecycleStepper extends StatelessWidget {
  const _EventLifecycleStepper({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    const steps = ['DRAFT', 'PUBLISHED', 'ONGOING', 'COMPLETED'];
    final active = steps.indexOf(status);
    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: i <= active
                        ? _EventColors.primaryContainer
                        : _EventColors.surfaceHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${i + 1}',
                      style: _EventText.step.copyWith(
                        color: i <= active ? Colors.white : _EventColors.muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(steps[i], style: _EventText.stepLabel),
              ],
            ),
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 13),
                color: i < active
                    ? _EventColors.primaryContainer
                    : _EventColors.surfaceHigh,
              ),
            ),
        ],
      ],
    );
  }
}

class _DraftInfoBanner extends StatelessWidget {
  const _DraftInfoBanner({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) => _EventInfoBanner(
    icon: Icons.edit_note,
    color: _EventColors.secondary,
    text:
        'Draft “${event.title}” dapat diperbarui sebelum diajukan untuk persetujuan Ketua.',
  );
}

class _EventInfoBanner extends StatelessWidget {
  const _EventInfoBanner({
    required this.icon,
    required this.color,
    required this.text,
  });
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 7),
        Expanded(child: Text(text, style: _EventText.info)),
      ],
    ),
  );
}

class _EventEmptyState extends StatelessWidget {
  const _EventEmptyState({required this.filter, required this.onCreate});
  final String filter;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: _EventColors.canvas,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_note_outlined,
              color: _EventColors.secondary,
              size: 27,
            ),
          ),
          const SizedBox(height: 11),
          Text(
            filter == 'ALL'
                ? 'Belum ada event'
                : 'Tidak ada event ${filter.toLowerCase()}',
            style: _EventText.emptyTitle,
          ),
          const SizedBox(height: 5),
          const Text(
            'Buat draft event untuk memulai administrasi kompetisi.',
            style: _EventText.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add),
            label: const Text('Buat Draft Event'),
          ),
        ],
      ),
    ),
  );
}

class _EventErrorState extends StatelessWidget {
  const _EventErrorState({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 32,
            color: _EventColors.muted,
          ),
          const SizedBox(height: 8),
          const Text('Data event belum dapat dimuat.', style: _EventText.body),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

String _rupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

String _formatEventDate(DateTime date) {
  const weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

class _EventColors {
  const _EventColors._();
  static const white = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFF0F3FF);
  static const surfaceHigh = Color(0xFFDEE8FF);
  static const primaryContainer = Color(0xFFE11D48);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const muted = Color(0xFF5C3F40);
  static const onSurface = Color(0xFF111C2D);
  static const error = Color(0xFFBA1A1A);
}

class _EventText {
  const _EventText._();
  static const title = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: _EventColors.onSurface,
  );
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _EventColors.muted,
  );
  static const body = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 1.35,
    color: _EventColors.muted,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
  static const filter = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const cardTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: _EventColors.onSurface,
  );
  static const metaLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .2,
    fontWeight: FontWeight.w600,
    color: _EventColors.muted,
  );
  static const metaValue = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: _EventColors.onSurface,
  );
  static const metric = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _EventColors.onSurface,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _EventColors.muted,
  );
  static const regulationHeading = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .2,
    fontWeight: FontWeight.w700,
    color: _EventColors.onSurface,
  );
  static const regulationLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    color: _EventColors.muted,
  );
  static const regulationDetail = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 8,
    fontWeight: FontWeight.w600,
    color: _EventColors.tertiary,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: _EventColors.onSurface,
  );
  static const technicalSmall = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _EventColors.muted,
  );
  static const quotaStatus = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 8,
    fontWeight: FontWeight.w700,
    color: _EventColors.tertiary,
  );
  static const step = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
  );
  static const stepLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 7,
    fontWeight: FontWeight.w700,
    color: _EventColors.muted,
  );
  static const info = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 1.35,
    color: _EventColors.muted,
  );
  static const emptyTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _EventColors.onSurface,
  );
}

class _EventShadows {
  const _EventShadows._();
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 7,
    offset: Offset(0, 2),
  );
}
