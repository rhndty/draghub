import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../services/event_service.dart';
import '../../../services/scrut_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/disqualification_confirm_dialog.dart';

class SekretarisScrutScreen extends StatefulWidget {
  const SekretarisScrutScreen({super.key});

  @override
  State<SekretarisScrutScreen> createState() => _SekretarisScrutScreenState();
}

class _SekretarisScrutScreenState extends State<SekretarisScrutScreen> {
  final _eventService = EventService();
  final _scrutService = ScrutService();
  late final Stream<List<EventModel>> _eventsStream;

  String? _eventId;
  String _filter = 'PENDING';

  @override
  void initState() {
    super.initState();
    _eventsStream = _eventService.getEventsStream();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EventModel>>(
      stream: _eventsStream,
      builder: (context, eventSnapshot) {
        final events = eventSnapshot.data ?? const <EventModel>[];
        final ongoingEvents = events
            .where((event) => event.status == 'ONGOING')
            .toList();
        EventModel? event;
        for (final candidate in ongoingEvents) {
          if (candidate.eventId == _eventId) event = candidate;
        }
        event ??= ongoingEvents.isEmpty ? null : ongoingEvents.first;
        final selectedEvent = event;
        if (selectedEvent != null && _eventId != selectedEvent.eventId) {
          _eventId = selectedEvent.eventId;
        }

        if (selectedEvent == null) {
          return const _QueueEmpty(
            message: 'Belum ada event ONGOING untuk inspeksi scrutineering.',
            icon: Icons.event_busy,
          );
        }

        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _scrutService.getScrutQueueStream(selectedEvent.eventId),
          builder: (context, queueSnapshot) {
            final queue = queueSnapshot.data ?? const <Map<String, dynamic>>[];
            final counts = _counts(queue);
            final filteredQueue = queue.where((entry) {
              final status = (entry['scrutineeringStatus'] ?? 'PENDING')
                  .toString();
              return _filter == 'ALL' || status == _filter;
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                _StationBanner(event: selectedEvent),
                const SizedBox(height: 14),
                _ScrutQueueSummary(
                  pending: counts['PENDING'] ?? 0,
                  passed: counts['PASSED'] ?? 0,
                  disqualified: counts['DISQUALIFIED'] ?? 0,
                ),
                const SizedBox(height: 16),
                const _ScrutSectionHeading(),
                const SizedBox(height: 8),
                _QueueFilters(
                  selected: _filter,
                  counts: counts,
                  onChanged: (value) => setState(() => _filter = value),
                ),
                const SizedBox(height: 12),
                if (queueSnapshot.hasError)
                  const _QueueEmpty(
                    message: 'Antrean scrutineering gagal dimuat.',
                    icon: Icons.cloud_off,
                  )
                else if (queueSnapshot.connectionState ==
                        ConnectionState.waiting &&
                    queue.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (filteredQueue.isEmpty)
                  _QueueEmpty(
                    message: _filter == 'PENDING'
                        ? 'Belum ada peserta PAID dan PRESENT yang menunggu ukur.'
                        : 'Tidak ada peserta pada filter ini.',
                  )
                else
                  ...filteredQueue.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _InspectionCard(event: selectedEvent, data: entry),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Map<String, int> _counts(List<Map<String, dynamic>> queue) {
    final pending = queue
        .where(
          (item) =>
              item['scrutineeringStatus'] == null ||
              item['scrutineeringStatus'] == 'PENDING',
        )
        .length;
    final passed = queue
        .where((item) => item['scrutineeringStatus'] == 'PASSED')
        .length;
    final dq = queue
        .where((item) => item['scrutineeringStatus'] == 'DISQUALIFIED')
        .length;
    return {'PENDING': pending, 'PASSED': passed, 'DISQUALIFIED': dq};
  }
}

class _StationBanner extends StatelessWidget {
  const _StationBanner({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ScrutColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(13),
        boxShadow: const [_ScrutShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _ScrutColors.primaryFixed,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.build_circle_outlined,
                  color: _ScrutColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MEJA INSPEKSI TEKNIS',
                      style: _ScrutText.stationTitle,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pemeriksaan peserta lunas & hadir',
                      style: _ScrutText.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: _ScrutColors.greenLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 7, color: _ScrutColors.tertiary),
                    SizedBox(width: 5),
                    Text('LIVE SCRUT', style: _ScrutText.live),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.flag_outlined,
                size: 16,
                color: _ScrutColors.secondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  event.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _ScrutText.eventTitle,
                ),
              ),
              const SizedBox(width: 8),
              const Text('STATION #02', style: _ScrutText.stationCode),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Icon(
                Icons.straighten,
                size: 15,
                color: _ScrutColors.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Batas piston ${_decimal(event.maxPistonDiameterMm)} mm • ${_vehicle(event.vehicleType)}',
                  style: _ScrutText.bodySmall,
                ),
              ),
              Text(
                '${event.bracketSeconds.toStringAsFixed(1)} dtk',
                style: _ScrutText.technical,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScrutQueueSummary extends StatelessWidget {
  const _ScrutQueueSummary({
    required this.pending,
    required this.passed,
    required this.disqualified,
  });
  final int pending;
  final int passed;
  final int disqualified;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _QueueMetric(
          label: 'MENUNGGU UKUR',
          value: pending,
          icon: Icons.pending_actions,
          color: _ScrutColors.primary,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _QueueMetric(
          label: 'LOLOS',
          value: passed,
          icon: Icons.check_circle_outline,
          color: _ScrutColors.tertiary,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _QueueMetric(
          label: 'DISKUALIFIKASI',
          value: disqualified,
          icon: Icons.gavel,
          color: _ScrutColors.error,
        ),
      ),
    ],
  );
}

class _QueueMetric extends StatelessWidget {
  const _QueueMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
    decoration: BoxDecoration(
      color: _ScrutColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(11),
      boxShadow: const [_ScrutShadows.small],
    ),
    child: Row(
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value', style: _ScrutText.metric.copyWith(color: color)),
              Text(
                label,
                style: _ScrutText.metricLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ScrutSectionHeading extends StatelessWidget {
  const _ScrutSectionHeading();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 5,
        height: 18,
        decoration: BoxDecoration(
          color: _ScrutColors.primaryContainer,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 8),
      const Expanded(
        child: Text('ANTREAN PEMERIKSAAN', style: _ScrutText.section),
      ),
      const Icon(Icons.sync, size: 16, color: _ScrutColors.tertiary),
    ],
  );
}

class _QueueFilters extends StatelessWidget {
  const _QueueFilters({
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  final String selected;
  final Map<String, int> counts;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const filters = <String, String>{
      'PENDING': 'Menunggu Ukur',
      'PASSED': 'Lolos',
      'DISQUALIFIED': 'Diskualifikasi',
    };
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.entries.map((entry) {
          final active = selected == entry.key;
          final color = entry.key == 'PASSED'
              ? _ScrutColors.tertiary
              : entry.key == 'DISQUALIFIED'
              ? _ScrutColors.error
              : _ScrutColors.primary;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onChanged(entry.key),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: active ? color : _ScrutColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active ? const [_ScrutShadows.small] : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      entry.key == 'PENDING'
                          ? Icons.pending
                          : entry.key == 'PASSED'
                          ? Icons.check_circle
                          : Icons.cancel,
                      size: 15,
                      color: active ? Colors.white : color,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      entry.value,
                      style: _ScrutText.filter.copyWith(
                        color: active
                            ? Colors.white
                            : _ScrutColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white.withValues(alpha: .2)
                            : _ScrutColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${counts[entry.key] ?? 0}',
                        style: _ScrutText.filterCount.copyWith(
                          color: active ? Colors.white : color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _InspectionCard extends StatefulWidget {
  const _InspectionCard({required this.event, required this.data});

  final EventModel event;
  final Map<String, dynamic> data;

  @override
  State<_InspectionCard> createState() => _InspectionCardState();
}

class _InspectionCardState extends State<_InspectionCard> {
  final _measurementController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _measurementController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _InspectionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data['registrationId'] != widget.data['registrationId']) {
      _measurementController.clear();
    }
  }

  double? get _measured {
    final current = double.tryParse(
      _measurementController.text.trim().replaceAll(',', '.'),
    );
    if (current != null) return current;
    return (widget.data['measuredPistonMm'] as num?)?.toDouble();
  }

  bool get _isOverspec =>
      _measured != null && _measured! > widget.event.maxPistonDiameterMm;

  @override
  Widget build(BuildContext context) {
    final status = (widget.data['scrutineeringStatus'] ?? 'PENDING').toString();
    final measured = _measured;
    final difference = measured == null
        ? 0.0
        : measured - widget.event.maxPistonDiameterMm;
    final startNumber = (widget.data['assignedStartNumber'] as num?)?.toInt();
    final statusColor = status == 'PASSED'
        ? _ScrutColors.tertiary
        : status == 'DISQUALIFIED'
        ? _ScrutColors.error
        : _ScrutColors.primary;

    return Container(
      decoration: BoxDecoration(
        color: _ScrutColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [_ScrutShadows.card],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            color: statusColor.withValues(alpha: .10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.build_circle,
                      size: 18,
                      color: _ScrutColors.primary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'MEJA INSPEKSI FISIK AKTIF',
                      style: _ScrutText.activeStation,
                    ),
                  ],
                ),
                Text(
                  status,
                  style: _ScrutText.live.copyWith(color: statusColor),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RiderInfo(data: widget.data, startNumber: startNumber),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _ScrutColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.straighten,
                        size: 18,
                        color: _ScrutColors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: Text(
                          'Batas Maksimal Piston Event',
                          style: _ScrutText.bodyMedium,
                        ),
                      ),
                      Text(
                        '${_decimal(widget.event.maxPistonDiameterMm)} mm (${_vehicle(widget.event.vehicleType)})',
                        style: _ScrutText.technical,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            color: _ScrutColors.surfaceContainerLow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pengukuran Diameter Piston',
                  style: _ScrutText.cardTitle,
                ),
                const SizedBox(height: 2),
                Text(
                  'Jangka Sorong Digital / Micrometer Kalibrasi • ${_vehicle(widget.event.vehicleType)}',
                  style: _ScrutText.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'DIAMETER PISTON AKTUAL (MM) *',
                      style: _ScrutText.measureLabel,
                    ),
                    Text('Toleransi 0.00 mm', style: _ScrutText.tolerance),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _ScrutColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [_ScrutShadows.small],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _measurementController,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: _ScrutText.measurement.copyWith(
                            color: _isOverspec
                                ? _ScrutColors.error
                                : _ScrutColors.primary,
                          ),
                          decoration: const InputDecoration(
                            hintText: '0.0',
                            suffixText: 'mm',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(_measurementController.clear),
                        icon: const Icon(
                          Icons.sync,
                          color: _ScrutColors.onSurfaceVariant,
                        ),
                        tooltip: 'Ukur ulang',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (measured != null)
                  _EvaluationBanner(
                    passed: !_isOverspec,
                    measured: measured,
                    limit: widget.event.maxPistonDiameterMm,
                    difference: difference,
                  )
                else
                  const Text(
                    'Masukkan hasil ukur aktual untuk evaluasi otomatis tanpa toleransi.',
                    style: _ScrutText.bodySmall,
                  ),
                const SizedBox(height: 10),
                _ComparisonGrid(
                  limit: widget.event.maxPistonDiameterMm,
                  measured: measured,
                  difference: difference,
                ),
                const SizedBox(height: 12),
                _ActionButtons(
                  passed: measured != null && !_isOverspec,
                  overspec: _isOverspec,
                  enabled:
                      measured != null &&
                      !_saving &&
                      status != 'PASSED' &&
                      status != 'DISQUALIFIED',
                  saving: _saving,
                  onPass: _submitPassed,
                  onDisqualify: _submitDisqualification,
                ),
                if (status == 'PASSED' || status == 'DISQUALIFIED') ...[
                  const SizedBox(height: 8),
                  Text(
                    'Hasil tersimpan: $status',
                    style: _ScrutText.savedStatus,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitPassed() async {
    final measured = _measured;
    if (measured == null) return;
    setState(() => _saving = true);
    try {
      await ScrutService().submitScrutResult(
        registrationId: widget.data['registrationId'].toString(),
        measuredPistonMm: measured,
        maxPistonDiameterMm: widget.event.maxPistonDiameterMm,
      );
      if (mounted) {
        _message('Hasil scrutineering PASSED berhasil disimpan.');
      }
    } catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''), error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submitDisqualification() async {
    final measured = _measured;
    if (measured == null || measured <= widget.event.maxPistonDiameterMm) {
      return;
    }
    final decision = await DisqualificationConfirmDialog.show(
      context,
      riderName:
          widget.data['memberName']?.toString() ??
          widget.data['riderName']?.toString() ??
          'Anggota',
      startNumber: (widget.data['assignedStartNumber'] as num?)?.toInt(),
      measuredPistonMm: measured,
      maximumPistonDiameterMm: widget.event.maxPistonDiameterMm,
    );
    if (decision == null || !mounted) {
      return;
    }
    setState(() => _saving = true);
    try {
      await ScrutService().submitScrutResult(
        registrationId: widget.data['registrationId'].toString(),
        measuredPistonMm: decision.measuredPistonMm,
        maxPistonDiameterMm: widget.event.maxPistonDiameterMm,
        disqualificationReason: decision.reason,
      );
      if (mounted) {
        _message('Diskualifikasi resmi telah dicatat.');
      }
    } catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''), error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? _ScrutColors.error : _ScrutColors.tertiary,
      ),
    );
  }
}

class _RiderInfo extends StatelessWidget {
  const _RiderInfo({required this.data, required this.startNumber});
  final Map<String, dynamic> data;
  final int? startNumber;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(
        radius: 24,
        backgroundColor: _ScrutColors.primary,
        child: Text(
          startNumber?.toString().padLeft(2, '0') ?? '--',
          style: _ScrutText.raceNumber,
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              data['memberName']?.toString() ??
                  data['riderName']?.toString() ??
                  'Anggota',
              style: _ScrutText.riderName,
            ),
            Text(
              '${data['teamName'] ?? data['bikeName'] ?? 'Tim Balap'} • ${data['bikeName'] ?? 'Motor'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ScrutText.bodySmall,
            ),
          ],
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Text('NO. START', style: _ScrutText.smallMuted),
          Text(
            '#${startNumber?.toString().padLeft(3, '0') ?? '---'}',
            style: _ScrutText.technicalPrimary,
          ),
        ],
      ),
    ],
  );
}

class _EvaluationBanner extends StatelessWidget {
  const _EvaluationBanner({
    required this.passed,
    required this.measured,
    required this.limit,
    required this.difference,
  });
  final bool passed;
  final double measured, limit, difference;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: passed ? _ScrutColors.greenLight : _ScrutColors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            passed ? Icons.check_circle : Icons.warning,
            color: passed ? _ScrutColors.tertiary : _ScrutColors.error,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  passed
                      ? 'REGULASI TERPENUHI (PASSED)'
                      : 'PERINGATAN REGULASI: OVERSPEC (+${_decimal(difference)} mm)',
                  style: passed
                      ? _ScrutText.passTitle
                      : _ScrutText.overspecTitle,
                ),
                const SizedBox(height: 3),
                Text(
                  passed
                      ? 'Ukuran aktual ${_decimal(measured)} mm memenuhi batas ${_decimal(limit)} mm. Kendaraan dapat dinyatakan lolos scrutineering.'
                      : 'Ukuran aktual ${_decimal(measured)} mm melebihi batas legal ${_decimal(limit)} mm. Kendaraan melanggar regulasi event.',
                  style: _ScrutText.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonGrid extends StatelessWidget {
  const _ComparisonGrid({
    required this.limit,
    required this.measured,
    required this.difference,
  });
  final double limit;
  final double? measured;
  final double difference;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _TelemetryCell(
          label: 'BATAS REGULASI',
          value: '${_decimal(limit)} mm',
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: _TelemetryCell(
          label: 'HASIL UKUR',
          value: measured == null ? '—' : '${_decimal(measured!)} mm',
          accent: measured != null && difference > 0,
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: _TelemetryCell(
          label: 'SELISIH',
          value: measured == null
              ? '—'
              : difference > 0
              ? '+${_decimal(difference)} mm'
              : '${_decimal(difference)} mm',
          accent: difference > 0,
          caption: measured == null
              ? null
              : difference > 0
              ? 'ILEGAL'
              : 'LEGAL',
        ),
      ),
    ],
  );
}

class _TelemetryCell extends StatelessWidget {
  const _TelemetryCell({
    required this.label,
    required this.value,
    this.accent = false,
    this.caption,
  });
  final String label, value;
  final bool accent;
  final String? caption;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
    decoration: BoxDecoration(
      color: accent ? _ScrutColors.errorLight : _ScrutColors.surface,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      children: [
        Text(label, textAlign: TextAlign.center, style: _ScrutText.cellLabel),
        Text(
          value,
          textAlign: TextAlign.center,
          style: accent ? _ScrutText.technicalDanger : _ScrutText.technical,
        ),
        if (caption != null)
          Text(
            caption!,
            style: _ScrutText.cellCaption.copyWith(
              color: accent ? _ScrutColors.error : _ScrutColors.tertiary,
            ),
          ),
      ],
    ),
  );
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.passed,
    required this.overspec,
    required this.enabled,
    required this.saving,
    required this.onPass,
    required this.onDisqualify,
  });
  final bool passed, overspec, enabled, saving;
  final VoidCallback onPass, onDisqualify;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton.icon(
          onPressed: enabled && overspec ? onDisqualify : null,
          icon: Icon(saving ? Icons.hourglass_top : Icons.gavel),
          label: Text(saving ? 'Menyimpan...' : 'Diskualifikasi Pembalap'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _ScrutColors.primaryContainer,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _ScrutColors.surfaceContainerHigh,
            disabledForegroundColor: _ScrutColors.onSurfaceVariant,
            textStyle: _ScrutText.actionButton,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton.icon(
          onPressed: enabled && passed ? onPass : null,
          icon: const Icon(Icons.lock_open),
          label: const Text('Loloskan Motor (Hanya bila ≤ batas)'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _ScrutColors.tertiary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _ScrutColors.surfaceContainerHigh,
            disabledForegroundColor: _ScrutColors.onSurfaceVariant,
            textStyle: _ScrutText.actionButton,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
      if (measuringLock(overspec, passed))
        Padding(
          padding: EdgeInsets.only(top: 5),
          child: Text(
            overspec
                ? 'Hasil ukur melebihi batas: keputusan DQ memerlukan konfirmasi dan alasan resmi.'
                : 'Masukkan hasil ukur untuk membuka keputusan sesuai regulasi.',
            style: _ScrutText.lockHint,
            textAlign: TextAlign.center,
          ),
        ),
    ],
  );
}

bool measuringLock(bool overspec, bool passed) => !overspec && !passed;

class _QueueEmpty extends StatelessWidget {
  const _QueueEmpty({required this.message, this.icon = Icons.fact_check});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: _ScrutColors.surface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Icon(icon, size: 40, color: _ScrutColors.onSurfaceVariant),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: _ScrutText.bodySmall),
      ],
    ),
  );
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');
String _vehicle(String value) =>
    value.toUpperCase() == 'MATIC' ? 'Matic' : 'Kopling';

class _ScrutColors {
  const _ScrutColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainer = Color(0xFFE7EEFF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const greenLight = Color(0xFFEAF8EF);
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);
  static const errorLight = Color(0xFFFFF1F0);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _ScrutText {
  const _ScrutText._();
  static const cardTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.onSurface,
  );
  static const stationTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.onSurface,
  );
  static const stationCode = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.secondary,
  );
  static const eventTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.secondary,
  );
  static const filter = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
  );
  static const filterCount = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
  );
  static const metric = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 17,
    height: 1,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const metricLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 8,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const section = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const activeStation = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.primary,
  );
  static const live = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.primary,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const riderName = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const raceNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const measureLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    letterSpacing: .5,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const tolerance = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.primaryContainer,
  );
  static const measurement = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 32,
    height: 36 / 32,
    letterSpacing: -.64,
    fontWeight: FontWeight.w700,
  );
  static const actionButton = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
  static const passTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.tertiary,
  );
  static const overspecTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.error,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: .28,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const technicalPrimary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: .28,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.primary,
  );
  static const technicalDanger = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: .28,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.error,
  );
  static const cellLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    height: 12 / 9,
    letterSpacing: .3,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const cellCaption = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    height: 12 / 9,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
  );
  static const lockHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 11,
    height: 15 / 11,
    color: _ScrutColors.error,
  );
  static const savedStatus = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.tertiary,
  );
}

class _ScrutShadows {
  const _ScrutShadows._();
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
