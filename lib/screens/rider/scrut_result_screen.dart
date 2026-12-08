import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/event_model.dart';
import '../../models/event_registration_model.dart';
import '../../services/podium_service.dart';
import '../../services/scrut_service.dart';
import '../../theme/app_theme.dart';

class ScrutResultScreen extends StatelessWidget {
  const ScrutResultScreen({
    super.key,
    required this.event,
    required this.registration,
  });

  final EventModel event;
  final EventRegistrationModel registration;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ScrutColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _ScrutHeader(),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: ScrutService().getScrutQueueStream(event.eventId),
                builder: (context, scrutSnapshot) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      _StatusTracker(event: event),
                      const SizedBox(height: 20),
                      FutureBuilder<String>(
                        future: _loadMemberName(registration),
                        builder: (context, nameSnapshot) => _ScrutSection(
                          event: event,
                          registration: registration,
                          memberName:
                              nameSnapshot.data ??
                              _memberName(registration.riderName),
                          scrutQueue: scrutSnapshot.data ?? const [],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _PodiumSection(event: event),
                      const SizedBox(height: 24),
                      _ExcludedSection(event: event),
                      const SizedBox(height: 12),
                      const _ActionBar(),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<String> _loadMemberName(EventRegistrationModel registration) async {
  final stored = _memberName(registration.riderName);
  final profile = await FirebaseFirestore.instance
      .collection('users')
      .doc(registration.userId)
      .get();
  final fullName = profile.data()?['fullName']?.toString().trim();
  return fullName == null || fullName.isEmpty ? stored : fullName;
}

class _ScrutHeader extends StatelessWidget {
  const _ScrutHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xE6FFFFFF),
        boxShadow: [_ScrutShadows.header],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back, size: 24),
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DRAGHUB RIDER', style: _ScrutText.brand),
                Text('Verifikasi Scrutineering', style: _ScrutText.headerTitle),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _ScrutColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, size: 18, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _StatusTracker extends StatelessWidget {
  const _StatusTracker({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ScrutColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_ScrutShadows.small],
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 10,
            height: 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _ScrutColors.tertiaryContainer,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HASIL RESMI TERVERIFIKASI',
                  style: _ScrutText.smallGreen,
                ),
                const SizedBox(height: 2),
                const Text(
                  'Inspeksi Teknis & Selebrasi Podium',
                  style: _ScrutText.sectionTitle,
                ),
              ],
            ),
          ),
          Icon(
            event.status == 'COMPLETED' ? Icons.verified : Icons.pending,
            color: _ScrutColors.primary,
            size: 22,
          ),
        ],
      ),
    );
  }
}

class _ScrutSection extends StatelessWidget {
  const _ScrutSection({
    required this.event,
    required this.registration,
    required this.memberName,
    required this.scrutQueue,
  });

  final EventModel event;
  final EventRegistrationModel registration;
  final String memberName;
  final List<Map<String, dynamic>> scrutQueue;

  @override
  Widget build(BuildContext context) {
    final passed =
        registration.scrutineeringStatus == ScrutineeringStatus.passed;
    final measured = registration.measuredPistonMm;
    final difference = measured == null
        ? null
        : measured - event.maxPistonDiameterMm;
    final inQueue = scrutQueue.any(
      (entry) =>
          entry['registrationId']?.toString() == registration.registrationId,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: const [
                Icon(Icons.build_circle, size: 22, color: _ScrutColors.primary),
                SizedBox(width: 6),
                Text(
                  'HASIL SCRUTINEERING TEKNIS',
                  style: _ScrutText.sectionTitle,
                ),
              ],
            ),
            const Text('1/1 UNIT', style: _ScrutText.smallMuted),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: passed
                ? _ScrutColors.surfaceContainerLowest
                : _ScrutColors.errorLight,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [_ScrutShadows.small],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ResultBadge(passed: passed),
                  Text(
                    inQueue ? 'MENUNGGU PETUGAS' : 'HASIL TERCATAT',
                    style: _ScrutText.smallMuted,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _RiderIdentity(
                registration: registration,
                memberName: memberName,
              ),
              const SizedBox(height: 12),
              _MeasurementTable(
                limit: event.maxPistonDiameterMm,
                measured: measured,
                passed: passed,
              ),
              if (difference != null && difference > 0) ...[
                const SizedBox(height: 10),
                _OverspecNotice(difference: difference),
              ],
              if (registration.disqualificationReason != null) ...[
                const SizedBox(height: 10),
                _OfficerNote(reason: registration.disqualificationReason!),
              ],
              if (passed) ...[const SizedBox(height: 10), const _SealNote()],
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultBadge extends StatelessWidget {
  const _ResultBadge({required this.passed});

  final bool passed;

  @override
  Widget build(BuildContext context) {
    final color = passed ? _ScrutColors.tertiary : _ScrutColors.error;
    final background = passed
        ? _ScrutColors.greenLight
        : _ScrutColors.errorBadge;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            passed ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            passed ? 'LOLOS SCRUT (PASSED)' : 'DISKUALIFIKASI (DISQUALIFIED)',
            style: _ScrutText.smallStatus.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _RiderIdentity extends StatelessWidget {
  const _RiderIdentity({required this.registration, required this.memberName});

  final EventRegistrationModel registration;
  final String memberName;

  @override
  Widget build(BuildContext context) {
    final number =
        registration.assignedStartNumber?.toString().padLeft(3, '0') ?? '---';
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _ScrutColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: _ScrutColors.primary,
            child: Text(
              number.substring(number.length > 2 ? number.length - 2 : 0),
              style: _ScrutText.raceNumber,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(memberName, style: _ScrutText.riderName),
                Text(
                  registration.bikeName,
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
              Text('#$number', style: _ScrutText.technicalPrimary),
            ],
          ),
        ],
      ),
    );
  }
}

class _MeasurementTable extends StatelessWidget {
  const _MeasurementTable({
    required this.limit,
    required this.measured,
    required this.passed,
  });

  final double limit;
  final double? measured;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MeasureRow(
          label: 'Batas Regulasi Kelas',
          value: 'Piston Maks. ${_decimal(limit)} mm',
        ),
        _MeasureRow(
          label: 'Ukur Aktual Jangka Sorong',
          value: measured == null
              ? 'Belum diukur'
              : '${_decimal(measured!)} mm',
          highlight: true,
          color: passed ? _ScrutColors.tertiary : _ScrutColors.error,
        ),
        const _MeasureRow(
          label: 'Stroke / Langkah Kruk As',
          value: 'Data sesuai pemeriksaan resmi',
        ),
        const _MeasureRow(
          label: 'Status Validasi',
          value: 'Tidak ada toleransi overspec',
        ),
      ],
    );
  }
}

class _MeasureRow extends StatelessWidget {
  const _MeasureRow({
    required this.label,
    required this.value,
    this.highlight = false,
    this.color,
  });

  final String label;
  final String value;
  final bool highlight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: highlight
            ? (color ?? _ScrutColors.greenLight).withValues(alpha: 0.12)
            : _ScrutColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: _ScrutText.bodySmall)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: _ScrutText.technical.copyWith(
                color: color ?? _ScrutColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverspecNotice extends StatelessWidget {
  const _OverspecNotice({required this.difference});

  final double difference;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _ScrutColors.errorBadge,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Overspec +${_decimal(difference)} mm',
        style: _ScrutText.technicalDanger,
      ),
    );
  }
}

class _OfficerNote extends StatelessWidget {
  const _OfficerNote({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        color: _ScrutColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.report_problem, size: 18, color: _ScrutColors.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Catatan Resmi: ',
                    style: TextStyle(
                      color: _ScrutColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: reason),
                ],
              ),
              style: _ScrutText.bodySmallOnSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _SealNote extends StatelessWidget {
  const _SealNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _ScrutColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user, size: 18, color: _ScrutColors.tertiary),
              SizedBox(width: 4),
              Text('Tersegel Tim Teknis', style: _ScrutText.smallGreen),
            ],
          ),
          Text('HASIL VALID', style: _ScrutText.smallMuted),
        ],
      ),
    );
  }
}

class _PodiumSection extends StatelessWidget {
  const _PodiumSection({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: PodiumService().getPodiumStream(event.eventId),
      builder: (context, snapshot) {
        if (event.status != 'COMPLETED') {
          return const _Notice(
            text: 'Podium akan tampil setelah event berstatus COMPLETED.',
          );
        }
        final podium = snapshot.data ?? const <Map<String, dynamic>>[];
        if (podium.isEmpty) {
          return const _Notice(text: 'Snapshot podium belum tersedia.');
        }
        final byRank = <int, Map<String, dynamic>>{
          for (final entry in podium)
            if (entry['rank'] is num) (entry['rank'] as num).toInt(): entry,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: _ScrutColors.primary,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events, size: 32, color: Colors.white),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PODIUM SELESAI • RESMI',
                          style: _ScrutText.smallLight,
                        ),
                        Text(
                          'Kelas Event Resmi',
                          style: _ScrutText.sectionWhite,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'FINAL HEAT',
                      style: _ScrutText.finalHeat,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 24, 8, 8),
              decoration: BoxDecoration(
                color: _ScrutColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: _PodiumPlace(entry: byRank[2], rank: 2)),
                  Expanded(
                    child: _PodiumPlace(entry: byRank[1], rank: 1, first: true),
                  ),
                  Expanded(child: _PodiumPlace(entry: byRank[3], rank: 3)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({
    required this.entry,
    required this.rank,
    this.first = false,
  });

  final Map<String, dynamic>? entry;
  final int rank;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final name = _memberName(entry?['riderName']);
    final start = entry?['startNumber']?.toString() ?? '-';
    final total = (entry?['totalTime'] as num?)?.toDouble();
    final color = first
        ? _ScrutColors.primaryContainer
        : _ScrutColors.surfaceContainerLowest;
    return Column(
      children: [
        if (first) const Icon(Icons.stars, size: 20, color: Colors.amber),
        Container(
          width: first ? 64 : 52,
          height: first ? 64 : 52,
          decoration: BoxDecoration(
            color: _ScrutColors.surfaceContainerHigh,
            shape: BoxShape.circle,
            border: first
                ? Border.all(color: _ScrutColors.primary, width: 3)
                : null,
          ),
          child: Icon(
            first ? Icons.workspace_premium : Icons.military_tech,
            color: first ? Colors.amber : _ScrutColors.onSurfaceVariant,
            size: first ? 32 : 26,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _ScrutText.podiumName,
        ),
        Text('#$start', style: _ScrutText.podiumNumber),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            boxShadow: const [_ScrutShadows.small],
          ),
          child: Column(
            children: [
              Text(
                '$rank',
                style: first ? _ScrutText.rankGold : _ScrutText.rank,
              ),
              Text(
                total == null ? '—' : '${total.toStringAsFixed(3)}s',
                style: _ScrutText.time.copyWith(
                  color: first ? Colors.white : _ScrutColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExcludedSection extends StatelessWidget {
  const _ExcludedSection({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: PodiumService().getExcludedResultsStream(event.eventId),
      builder: (context, snapshot) {
        final excluded = snapshot.data ?? const <Map<String, dynamic>>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'CATATAN KHUSUS & PENALTI HEAT',
                  style: _ScrutText.smallMutedBold,
                ),
                Text(
                  '${excluded.length} Insiden',
                  style: _ScrutText.smallMuted,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (excluded.isEmpty)
              const _Notice(
                text: 'Belum ada catatan BREAKOUT, JUMP_START, atau DNF.',
              )
            else
              ...excluded.map((entry) => _ExcludedRow(entry: entry)),
          ],
        );
      },
    );
  }
}

class _ExcludedRow extends StatelessWidget {
  const _ExcludedRow({required this.entry});

  final Map<String, dynamic> entry;

  @override
  Widget build(BuildContext context) {
    final status = entry['status']?.toString() ?? 'DNF';
    final time = (entry['totalTime'] as num?)?.toDouble();
    final color = status == 'BREAKOUT'
        ? _ScrutColors.primary
        : status == 'JUMP_START'
        ? _ScrutColors.error
        : _ScrutColors.onSurfaceVariant;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        color: _ScrutColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(8)),
        boxShadow: [_ScrutShadows.small],
      ),
      child: Row(
        children: [
          Icon(
            status == 'BREAKOUT'
                ? Icons.speed
                : status == 'JUMP_START'
                ? Icons.warning
                : Icons.cancel_presentation,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _StatusChip(status: status, color: color),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '${entry['startNumber'] ?? '-'} • ${_memberName(entry['riderName'])}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _ScrutText.rowTitle,
                      ),
                    ),
                  ],
                ),
                Text(_excludedDescription(status), style: _ScrutText.bodySmall),
              ],
            ),
          ),
          Text(
            status == 'DNF' ? 'NO TIME' : '${time?.toStringAsFixed(3) ?? '-'}s',
            style: _ScrutText.technicalDanger.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

String _memberName(Object? value) {
  final name = value?.toString().trim();
  if (name == null || name.isEmpty || name.toLowerCase() == 'pembalap') {
    return 'Anggota';
  }
  return name;
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.color});

  final String status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(status, style: _ScrutText.smallChip.copyWith(color: color)),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.download),
            label: const Text('Unduh Berita Acara'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.share),
            label: const Text('Bagikan Podium'),
          ),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ScrutColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: _ScrutText.bodySmall),
    );
  }
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _excludedDescription(String status) => switch (status) {
  'BREAKOUT' =>
    'Waktu lebih cepat dari batas braket — didiskualifikasi dan tidak masuk podium.',
  'JUMP_START' => 'False start dari sensor start gate.',
  _ => 'Peserta tidak menyelesaikan lintasan.',
};

class _ScrutColors {
  const _ScrutColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const tertiary = Color(0xFF006847);
  static const tertiaryContainer = Color(0xFF00845A);
  static const greenLight = Color(0xFFE9FBEF);
  static const error = Color(0xFFBA1A1A);
  static const errorLight = Color(0xFFFFF1F0);
  static const errorBadge = Color(0xFFFFDAD6);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _ScrutText {
  const _ScrutText._();

  static const brand = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.primary,
  );
  static const headerTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.onSurface,
  );
  static const smallGreen = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.tertiary,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.onSurface,
  );
  static const sectionWhite = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const smallMutedBold = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const smallStatus = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
  );
  static const raceNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const riderName = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const bodySmallOnSurface = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _ScrutColors.onSurface,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const technicalPrimary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.primary,
  );
  static const technicalDanger = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.error,
  );
  static const smallChip = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
  );
  static const rowTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const smallLight = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: Colors.white70,
  );
  static const finalHeat = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.primary,
  );
  static const podiumName = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurface,
  );
  static const podiumNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const rank = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: _ScrutColors.onSurfaceVariant,
  );
  static const rankGold = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const time = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );
}

class _ScrutShadows {
  const _ScrutShadows._();
  static const header = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 8,
    offset: Offset(0, 1),
  );
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
}
