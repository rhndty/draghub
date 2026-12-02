import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../services/event_service.dart';
import '../../../services/event_status_service.dart';
import '../../../theme/app_theme.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventControlScreen extends StatefulWidget {
  const EventControlScreen({super.key, this.onOpenTelemetry});

  final VoidCallback? onOpenTelemetry;

  @override
  State<EventControlScreen> createState() => _EventControlScreenState();
}

class _EventControlScreenState extends State<EventControlScreen> {
  String _filter = 'ALL';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EventModel>>(
      stream: EventService().getEventsStream(),
      builder: (context, snapshot) {
        final events = (snapshot.data ?? const <EventModel>[])
            .where((event) => _filter == 'ALL' || event.status == _filter)
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _AuthorizationStrip(),
            const SizedBox(height: 12),
            _ReviewBanner(
              draftCount: events.where((e) => e.status == 'DRAFT').length,
            ),
            const SizedBox(height: 12),
            const _LifecycleSectionHeading(),
            const SizedBox(height: 10),
            _StatusFilters(
              selected: _filter,
              onChanged: (value) => setState(() => _filter = value),
            ),
            const SizedBox(height: 14),
            if (events.isEmpty)
              const _EmptyEventList()
            else
              ...events.map(
                (event) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _EventLifecycleCard(
                    event: event,
                    onOpenTelemetry: widget.onOpenTelemetry,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AuthorizationStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseAuth.instance.currentUser == null
            ? null
            : FirebaseFirestore.instance
                  .collection('users')
                  .doc(FirebaseAuth.instance.currentUser!.uid)
                  .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data();
          final kta =
              (data?['imiLicenseNumber'] ?? data?['ktaNumber'] ?? 'KTA-IMI: —')
                  .toString();
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: _KetuaColors.canvas,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Icon(Icons.circle, size: 9, color: _KetuaColors.primary),
                SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'OTORISASI MEJA PIMPINAN',
                    style: _KetuaText.overline,
                  ),
                ),
                Text(
                  kta.startsWith('KTA') ? kta : 'KTA-IMI: $kta',
                  style: _KetuaText.technicalSmall,
                ),
              ],
            ),
          );
        },
      );
}

class _ReviewBanner extends StatelessWidget {
  const _ReviewBanner({required this.draftCount});
  final int draftCount;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _KetuaColors.secondaryFixed.withValues(alpha: .5),
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [_KetuaShadows.small],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _KetuaColors.white,
                borderRadius: BorderRadius.circular(9),
                boxShadow: const [_KetuaShadows.small],
              ),
              child: const Icon(
                Icons.assignment_late_outlined,
                color: _KetuaColors.secondary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draftCount > 0
                        ? 'REVIEW & VALIDASI • $draftCount DRAFT'
                        : 'REVIEW & VALIDASI',
                    style: _KetuaText.bannerOverline,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    draftCount > 0
                        ? 'DRAFT EVENT MENUNGGU PERSETUJUAN KETUA'
                        : 'OTORISASI EVENT & KONTROL BALAP',
                    style: _KetuaText.bannerTitle,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Periksa detail event dan regulasi sebelum mengubah status.',
                    style: _KetuaText.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _LifecycleSectionHeading extends StatelessWidget {
  const _LifecycleSectionHeading();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 5,
        height: 18,
        decoration: BoxDecoration(
          color: _KetuaColors.primaryContainer,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 8),
      const Expanded(
        child: Text(
          'KONTROL SIKLUS EVENT REAL-TIME',
          style: _KetuaText.section,
        ),
      ),
      const Icon(Icons.sync, size: 16, color: _KetuaColors.tertiary),
    ],
  );
}

class _StatusFilters extends StatelessWidget {
  const _StatusFilters({required this.selected, required this.onChanged});
  final String selected;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) {
    const items = <String, String>{
      'ALL': 'Semua',
      'DRAFT': 'Draft',
      'PUBLISHED': 'Dipublikasikan',
      'ONGOING': 'Berlangsung',
      'COMPLETED': 'Selesai',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.entries
            .map(
              (entry) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () => onChanged(entry.key),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected == entry.key
                          ? _KetuaColors.primaryContainer
                          : _KetuaColors.white,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [_KetuaShadows.small],
                    ),
                    child: Text(
                      entry.value,
                      style: _KetuaText.filter.copyWith(
                        color: selected == entry.key
                            ? Colors.white
                            : _KetuaColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _EventLifecycleCard extends StatelessWidget {
  const _EventLifecycleCard({required this.event, this.onOpenTelemetry});
  final EventModel event;
  final VoidCallback? onOpenTelemetry;

  @override
  Widget build(BuildContext context) {
    final action = switch (event.status) {
      'DRAFT' => 'Publikasikan Draft',
      'PUBLISHED' => 'Mulai Balap',
      'ONGOING' => 'Selesaikan Event',
      _ => null,
    };
    final isDraft = event.status == 'DRAFT';
    final isOngoing = event.status == 'ONGOING';
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _KetuaColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [_KetuaShadows.card],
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
                      style: _KetuaText.eyebrow,
                    ),
                    const SizedBox(height: 3),
                    Text(event.title, style: _KetuaText.cardTitle),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(status: event.status),
            ],
          ),
          const SizedBox(height: 12),
          _EventMetaPanel(event: event),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricPanel(
                  label: 'BIAYA REGISTRASI',
                  value: _rupiah(event.registrationFee),
                  detail: 'per pembalap resmi',
                  icon: Icons.payments_outlined,
                  valueColor: _KetuaColors.primaryContainer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricPanel(
                  label: 'KAPASITAS RIDER',
                  value: '${event.registeredCount}/${event.quota}',
                  detail: '${event.remainingQuota} slot tersisa',
                  icon: Icons.groups_outlined,
                  valueColor: _KetuaColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: const [
              Expanded(
                child: Text(
                  'SPESIFIKASI REGULASI KELAS TUNGGAL',
                  style: _KetuaText.regulationHeading,
                ),
              ),
              Text('KETENTUAN EVENT', style: _KetuaText.smallMuted),
            ],
          ),
          const SizedBox(height: 7),
          _RegulationStrip(event: event),
          const SizedBox(height: 14),
          _LifecycleStepper(status: event.status),
          if (isDraft) ...[
            const SizedBox(height: 12),
            _ReviewNote(event: event),
          ],
          if (action != null) ...[
            const SizedBox(height: 14),
            if (isDraft)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmReject(context),
                      icon: const Icon(Icons.close),
                      label: const Text('Tolak Draft'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _KetuaColors.primaryContainer,
                        side: const BorderSide(
                          color: _KetuaColors.primaryFixed,
                        ),
                        minimumSize: const Size(0, 48),
                        textStyle: _KetuaText.button,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _confirm(context, action),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Setujui & Rilis'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _KetuaColors.tertiary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 48),
                        textStyle: _KetuaText.button,
                      ),
                    ),
                  ),
                ],
              )
            else
              _LifecycleActionButton(
                status: event.status,
                action: action,
                onPressed: () => _confirm(context, action),
              ),
          ],
          if (isOngoing && onOpenTelemetry != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onOpenTelemetry,
                icon: const Icon(Icons.timer_outlined),
                label: const Text('Buka Pencatatan Hasil Waktu Balap'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  textStyle: _KetuaText.button,
                ),
              ),
            ),
          ],
          if (isOngoing) ...[
            const SizedBox(height: 10),
            const _CompletionWarning(),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmReject(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tolak draft event?'),
        content: Text(
          'Draft “${event.title}” akan ditolak dan tidak dipublikasikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tolak Draft'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await EventStatusService().rejectDraft(event.eventId);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Draft event ditolak.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: _KetuaColors.error,
          ),
        );
      }
    }
  }

  Future<void> _confirm(BuildContext context, String action) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(action),
        content: Text(
          action == 'Selesaikan Event'
              ? 'Event akan dikunci, input waktu ditutup, dan podium dihitung dari hasil resmi.'
              : 'Pastikan regulasi event sudah diperiksa sebelum melanjutkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Konfirmasi'),
          ),
        ],
      ),
    );
    if (yes != true) {
      return;
    }
    try {
      final service = EventStatusService();
      if (action == 'Publikasikan Draft') {
        await service.approveDraft(event.eventId);
      }
      if (action == 'Mulai Balap') {
        await service.startEvent(event.eventId);
      }
      if (action == 'Selesaikan Event') {
        await service.completeEvent(eventId: event.eventId);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$action berhasil.')));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: _KetuaColors.error,
          ),
        );
      }
    }
  }
}

class _EventMetaPanel extends StatelessWidget {
  const _EventMetaPanel({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: _KetuaColors.canvas,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        _MetaRow(
          icon: Icons.calendar_today_outlined,
          iconColor: _KetuaColors.primaryContainer,
          label: 'JADWAL EVENT',
          value: _formatEventDate(event.eventDate),
        ),
        const SizedBox(height: 10),
        _MetaRow(
          icon: Icons.location_on_outlined,
          iconColor: _KetuaColors.secondary,
          label: 'ARENA KOMPETISI',
          value: event.location,
          trailing: '201M',
        ),
      ],
    ),
  );
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String label, value;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 31,
        height: 31,
        decoration: const BoxDecoration(
          color: _KetuaColors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17, color: iconColor),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: _KetuaText.metaLabel),
            Text(
              value,
              style: _KetuaText.metaValue,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      if (trailing != null) Text(trailing!, style: _KetuaText.technicalSmall),
    ],
  );
}

class _MetricPanel extends StatelessWidget {
  const _MetricPanel({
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
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: _KetuaColors.canvas,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: _KetuaText.metaLabel)),
            Icon(icon, size: 17, color: valueColor),
          ],
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: _KetuaText.metric.copyWith(color: valueColor),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          style: _KetuaText.smallMuted,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
}

class _ReviewNote extends StatelessWidget {
  const _ReviewNote({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _KetuaColors.surfaceContainerHigh.withValues(alpha: .45),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.fact_check_outlined,
          size: 17,
          color: _KetuaColors.muted,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CATATAN VERIFIKASI KETUA',
                style: _KetuaText.noteTitle,
              ),
              const SizedBox(height: 3),
              Text(
                'Pastikan regulasi ${event.className.isEmpty ? 'kelas event' : event.className} sesuai panduan IMI dan kapasitas paddock telah dikonfirmasi sebelum event dirilis.',
                style: _KetuaText.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LifecycleActionButton extends StatelessWidget {
  const _LifecycleActionButton({
    required this.status,
    required this.action,
    required this.onPressed,
  });

  final String status, action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final starting = status == 'PUBLISHED';
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: starting
              ? _KetuaColors.tertiary
              : _KetuaColors.primaryContainer,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          elevation: 2,
        ),
        child: Row(
          children: [
            Icon(starting ? Icons.sports_score : Icons.lock_clock, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    starting
                        ? 'Mulai Event (Set ONGOING)'
                        : 'Akhiri Event (Set COMPLETED)',
                    style: _KetuaText.actionTitle,
                  ),
                  Text(
                    starting
                        ? 'Aktifkan timekeeper dan pencatatan ET lintasan'
                        : 'Kunci data balap dan finalisasi hasil podium',
                    style: _KetuaText.actionDetail,
                  ),
                ],
              ),
            ),
            Icon(starting ? Icons.play_arrow : Icons.stop, size: 22),
          ],
        ),
      ),
    );
  }
}

class _CompletionWarning extends StatelessWidget {
  const _CompletionWarning();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _KetuaColors.errorContainer.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(9),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.warning_amber_rounded, size: 18, color: _KetuaColors.error),
        SizedBox(width: 7),
        Expanded(
          child: Text(
            'Mengubah status menjadi COMPLETED akan memfinalisasi podium dan menutup input waktu secara permanen.',
            style: _KetuaText.warning,
          ),
        ),
      ],
    ),
  );
}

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
  final weekday = weekdays[date.weekday - 1];
  final month = months[date.month - 1];
  return '$weekday, ${date.day} $month ${date.year}';
}

class _RegulationStrip extends StatelessWidget {
  const _RegulationStrip({required this.event});
  final EventModel event;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: _KetuaColors.canvas,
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
            detail: 'Legal IMI',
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
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
    decoration: BoxDecoration(
      color: _KetuaColors.white,
      borderRadius: BorderRadius.circular(7),
      boxShadow: const [_KetuaShadows.small],
    ),
    child: Column(
      children: [
        Text(
          label,
          style: _KetuaText.regulationLabel,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: _KetuaText.technical.copyWith(
              color: accent
                  ? _KetuaColors.primaryContainer
                  : _KetuaColors.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          style: _KetuaText.regulationDetail.copyWith(
            color: accent
                ? _KetuaColors.primaryContainer
                : _KetuaColors.tertiary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _LifecycleStepper extends StatelessWidget {
  const _LifecycleStepper({required this.status});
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
                  width: 23,
                  height: 23,
                  decoration: BoxDecoration(
                    color: i <= active
                        ? _KetuaColors.primaryContainer
                        : _KetuaColors.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: i <= active ? Colors.white : _KetuaColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(steps[i], style: _KetuaText.step),
              ],
            ),
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Container(
                height: 2,
                color: i < active
                    ? _KetuaColors.primaryContainer
                    : _KetuaColors.surfaceContainerHigh,
              ),
            ),
        ],
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: switch (status) {
        'ONGOING' => _KetuaColors.tertiaryFixed,
        'PUBLISHED' => _KetuaColors.secondaryFixed,
        'DRAFT' => _KetuaColors.secondaryFixed.withValues(alpha: .55),
        'COMPLETED' => _KetuaColors.surfaceContainerHigh,
        _ => _KetuaColors.primaryFixed,
      },
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(status, style: _KetuaText.status),
  );
}

class _EmptyEventList extends StatelessWidget {
  const _EmptyEventList();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Text(
      'Belum ada event pada filter ini.',
      textAlign: TextAlign.center,
      style: _KetuaText.bodySmall,
    ),
  );
}

String _rupiah(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

class _KetuaColors {
  const _KetuaColors._();
  static const white = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFF0F3FF);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const onSurface = Color(0xFF111C2D);
  static const muted = Color(0xFF5C3F40);
}

class _KetuaText {
  const _KetuaText._();
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.primary,
  );
  static const cardTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: _KetuaColors.onSurface,
  );
  static const eyebrow = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .45,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.muted,
  );
  static const section = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.onSurface,
  );
  static const bannerOverline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .35,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.secondary,
  );
  static const bannerTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.onSurface,
  );
  static const metaLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .2,
    fontWeight: FontWeight.w600,
    color: _KetuaColors.muted,
  );
  static const metaValue = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: _KetuaColors.onSurface,
  );
  static const metric = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.onSurface,
  );
  static const regulationHeading = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .25,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.onSurface,
  );
  static const regulationLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    color: _KetuaColors.muted,
  );
  static const regulationDetail = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 8,
    fontWeight: FontWeight.w600,
    color: _KetuaColors.tertiary,
  );
  static const noteTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.onSurface,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
  static const actionTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const actionDetail = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w400,
    color: Colors.white70,
  );
  static const warning = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 11,
    height: 1.35,
    color: _KetuaColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    color: _KetuaColors.muted,
  );
  static const filter = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _KetuaColors.muted,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.onSurface,
  );
  static const technicalSmall = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.muted,
  );
  static const step = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 8,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.muted,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _KetuaColors.primary,
  );
}

class _KetuaShadows {
  const _KetuaShadows._();
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  );
}
