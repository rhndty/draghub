import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../services/event_service.dart';
import '../../../services/scrut_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/disqualification_confirm_dialog.dart';

class ScrutScreen extends StatefulWidget {
  const ScrutScreen({super.key, this.logOnly = false});

  final bool logOnly;

  @override
  State<ScrutScreen> createState() => _ScrutScreenState();
}

class _ScrutScreenState extends State<ScrutScreen> {
  String _section = 'RESCRUT';
  String? _eventId;
  late final Stream<List<EventModel>> _eventsStream;

  @override
  void initState() {
    super.initState();
    _eventsStream = EventService().getOngoingEventsStream();
    if (widget.logOnly) _section = 'LOG';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EventModel>>(
      stream: _eventsStream,
      builder: (context, snapshot) {
        final events = snapshot.data ?? const <EventModel>[];
        final event =
            events.where((item) => item.eventId == _eventId).firstOrNull ??
            (events.isEmpty ? null : events.first);
        if (event == null) {
          return const Center(
            child: Text(
              'Belum ada event ONGOING.',
              style: _OfficialText.bodySmall,
            ),
          );
        }
        _eventId ??= event.eventId;
        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: ScrutService().getScrutQueueStream(event.eventId),
          builder: (context, queueSnapshot) {
            final queue = queueSnapshot.data ?? const <Map<String, dynamic>>[];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                const _ScrutHero(),
                const SizedBox(height: 12),
                _OfficialContextBar(event: event),
                const SizedBox(height: 12),
                _SectionTabs(
                  selected: _section,
                  onChanged: (value) => setState(() => _section = value),
                ),
                const SizedBox(height: 14),
                if (_section == 'RESCRUT')
                  _RescrutSection(event: event, queue: queue)
                else
                  _DqAuditSection(event: event, queue: queue),
              ],
            );
          },
        );
      },
    );
  }
}

class _ScrutHero extends StatelessWidget {
  const _ScrutHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: const BoxDecoration(
      color: _OfficialColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_OfficialShadows.card],
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _OfficialColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.balance, color: _OfficialColors.primary),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OTORITAS SCRUTINEERING KETUA',
                style: _OfficialText.overline,
              ),
              Text('Scrut Ulang & Log DQ', style: _OfficialText.heroTitle),
              Text(
                'Verifikasi keberatan dan audit keputusan diskualifikasi.',
                style: _OfficialText.bodySmall,
              ),
            ],
          ),
        ),
        const Icon(Icons.verified_user, color: _OfficialColors.tertiary),
      ],
    ),
  );
}

class _OfficialContextBar extends StatelessWidget {
  const _OfficialContextBar({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: _OfficialColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          const Icon(Icons.circle, size: 9, color: _OfficialColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'ARBITRASE PADDOCK TERBUKA',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _OfficialText.overline,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              event.location,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: _OfficialText.eventContext,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _OfficialColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _Tab(
            label: 'Scrut Ulang',
            icon: Icons.balance,
            value: 'RESCRUT',
            selected: selected == 'RESCRUT',
            onTap: onChanged,
          ),
          _Tab(
            label: 'Log DQ & Audit',
            icon: Icons.gavel,
            value: 'LOG',
            selected: selected == 'LOG',
            onTap: onChanged,
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.icon,
    required this.value,
    required this.selected,
    required this.onTap,
  });
  final String label, value;
  final IconData icon;
  final bool selected;
  final ValueChanged<String> onTap;
  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: () => onTap(value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? _OfficialColors.primaryContainer
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? Colors.white : _OfficialColors.muted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: _OfficialText.tab.copyWith(
                color: selected ? Colors.white : _OfficialColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RescrutSection extends StatelessWidget {
  const _RescrutSection({required this.event, required this.queue});
  final EventModel event;
  final List<Map<String, dynamic>> queue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'KASUS KEBERATAN AKTIF',
          style: _OfficialText.sectionHeading,
        ),
        const SizedBox(height: 4),
        const Text(
          'Peserta PAID + PRESENT dapat diperiksa ulang oleh Ketua/Wakil.',
          style: _OfficialText.bodySmall,
        ),
        const SizedBox(height: 10),
        if (queue.isEmpty)
          const _EmptyState(
            message: 'Belum ada peserta hadir yang masuk antrean scrut ulang.',
          )
        else
          ...queue.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _RescrutCard(event: event, data: entry),
            ),
          ),
      ],
    );
  }
}

class _RescrutCard extends StatefulWidget {
  const _RescrutCard({required this.event, required this.data});
  final EventModel event;
  final Map<String, dynamic> data;
  @override
  State<_RescrutCard> createState() => _RescrutCardState();
}

class _RescrutCardState extends State<_RescrutCard> {
  final _measure = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _measure.dispose();
    super.dispose();
  }

  double? get _value =>
      double.tryParse(_measure.text.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final actual = _value;
    final overspec =
        actual != null && actual > widget.event.maxPistonDiameterMm;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _OfficialColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [_OfficialShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _OfficialColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '#${((widget.data['assignedStartNumber'] as num?)?.toInt() ?? 0).toString().padLeft(3, '0')}',
                  style: _OfficialText.number,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.data['memberName']?.toString() ??
                          widget.data['riderName']?.toString() ??
                          'Anggota',
                      style: _OfficialText.rider,
                    ),
                    Text(
                      widget.data['bikeName']?.toString() ?? 'Motor balap',
                      style: _OfficialText.bodySmall,
                    ),
                  ],
                ),
              ),
              const _StatusChip(label: 'PAID • PRESENT'),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _OfficialColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Batas Regulasi Event',
                  style: _OfficialText.bodySmall,
                ),
                Text(
                  '${_decimal(widget.event.maxPistonDiameterMm)} mm',
                  style: _OfficialText.technical,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'DIAMETER PISTON AKTUAL (MM)',
            style: _OfficialText.measureLabel,
          ),
          const SizedBox(height: 5),
          TextField(
            controller: _measure,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: _OfficialText.measurement,
            decoration: const InputDecoration(
              hintText: '00.00',
              suffixText: 'mm',
              filled: true,
              fillColor: _OfficialColors.surfaceContainerLow,
              border: OutlineInputBorder(borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 8),
          if (actual != null)
            _Evaluation(
              actual: actual,
              limit: widget.event.maxPistonDiameterMm,
              overspec: overspec,
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _saving || actual == null
                  ? null
                  : () => _submit(context, actual, overspec),
              icon: Icon(overspec ? Icons.gavel : Icons.check_circle),
              label: Text(
                _saving
                    ? 'Menyimpan...'
                    : overspec
                    ? 'Konfirmasi DQ via Dialog'
                    : 'Simpan Hasil Scrut Ulang',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: overspec
                    ? _OfficialColors.primaryContainer
                    : _OfficialColors.tertiary,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit(
    BuildContext context,
    double actual,
    bool overspec,
  ) async {
    String? reason;
    if (overspec) {
      final decision = await DisqualificationConfirmDialog.show(
        context,
        riderName:
            widget.data['memberName']?.toString() ??
            widget.data['riderName']?.toString() ??
            'Anggota',
        startNumber: (widget.data['assignedStartNumber'] as num?)?.toInt(),
        measuredPistonMm: actual,
        maximumPistonDiameterMm: widget.event.maxPistonDiameterMm,
      );
      if (decision == null) return;
      actual = decision.measuredPistonMm;
      reason = decision.reason;
    }
    setState(() => _saving = true);
    try {
      await ScrutService().submitScrutResult(
        registrationId: widget.data['registrationId'].toString(),
        measuredPistonMm: actual,
        maxPistonDiameterMm: widget.event.maxPistonDiameterMm,
        disqualificationReason: reason,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hasil scrut ulang tersimpan.')),
        );
      }
      _measure.clear();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: _OfficialColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _Evaluation extends StatelessWidget {
  const _Evaluation({
    required this.actual,
    required this.limit,
    required this.overspec,
  });
  final double actual, limit;
  final bool overspec;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: overspec ? _OfficialColors.errorLight : _OfficialColors.greenLight,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        Icon(
          overspec ? Icons.warning : Icons.check_circle,
          color: overspec ? _OfficialColors.error : _OfficialColors.tertiary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            overspec
                ? 'OVERSPEC +${_decimal(actual - limit)} mm • tetap diskualifikasi'
                : 'PASSED • ukuran ${_decimal(actual)} mm ≤ batas ${_decimal(limit)} mm',
            style: overspec ? _OfficialText.danger : _OfficialText.success,
          ),
        ),
      ],
    ),
  );
}

class _DqAuditSection extends StatelessWidget {
  const _DqAuditSection({required this.event, required this.queue});
  final EventModel event;
  final List<Map<String, dynamic>> queue;
  @override
  Widget build(BuildContext context) {
    final dq = queue
        .where((entry) => entry['scrutineeringStatus'] == 'DISQUALIFIED')
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'LOG DISKUALIFIKASI & AUDIT',
              style: _OfficialText.sectionHeading,
            ),
            Text('${dq.length} Catatan', style: _OfficialText.smallMuted),
          ],
        ),
        const SizedBox(height: 8),
        if (dq.isEmpty)
          const _EmptyState(
            message: 'Belum ada peserta DISQUALIFIED pada event ini.',
          )
        else
          ...dq.map((entry) => _AuditCard(event: event, entry: entry)),
      ],
    );
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({required this.event, required this.entry});
  final EventModel event;
  final Map<String, dynamic> entry;
  @override
  Widget build(BuildContext context) {
    final actual = (entry['measuredPistonMm'] as num?)?.toDouble();
    final difference = actual == null
        ? null
        : actual - event.maxPistonDiameterMm;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: const BoxDecoration(
        color: _OfficialColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(10)),
        boxShadow: [_OfficialShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${entry['assignedStartNumber'] ?? '-'} • ${entry['memberName'] ?? entry['riderName'] ?? 'Anggota'}',
                  style: _OfficialText.rider,
                ),
              ),
              const _StatusChip(label: 'DISQUALIFIED'),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '${entry['bikeName'] ?? 'Motor'} • Batas ${_decimal(event.maxPistonDiameterMm)} mm • Aktual ${actual == null ? '-' : _decimal(actual)} mm',
            style: _OfficialText.bodySmall,
          ),
          if (difference != null)
            Text(
              'Overspec +${_decimal(difference)} mm',
              style: _OfficialText.danger,
            ),
          Text(
            'Petugas: ${entry['scrutineeredBy'] ?? 'Petugas scrut'} • ${entry['scrutineeredAt'] ?? 'Timestamp audit'}',
            style: _OfficialText.smallMuted,
          ),
          Text(
            'Alasan: ${entry['disqualificationReason'] ?? '-'}',
            style: _OfficialText.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: _OfficialColors.errorLight,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(label, style: _OfficialText.dangerSmall),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: _OfficialColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: _OfficialText.bodySmall,
    ),
  );
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

class _OfficialColors {
  const _OfficialColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const tertiary = Color(0xFF006847);
  static const greenLight = Color(0xFFE9FBEF);
  static const error = Color(0xFFBA1A1A);
  static const errorLight = Color(0xFFFFF1F0);
  static const onSurface = Color(0xFF111C2D);
  static const muted = Color(0xFF5C3F40);
}

class _OfficialText {
  const _OfficialText._();
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.primary,
  );
  static const eventContext = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.muted,
  );
  static const sectionHeading = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.onSurface,
  );
  static const heroTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.onSurface,
  );
  static const tab = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _OfficialColors.muted,
  );
  static const number = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.primary,
  );
  static const rider = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: _OfficialColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    color: _OfficialColors.muted,
  );
  static const measureLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.onSurface,
  );
  static const measurement = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 32,
    fontWeight: FontWeight.w700,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.onSurface,
  );
  static const success = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.tertiary,
  );
  static const danger = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.error,
  );
  static const dangerSmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _OfficialColors.error,
  );
}

class _OfficialShadows {
  const _OfficialShadows._();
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
