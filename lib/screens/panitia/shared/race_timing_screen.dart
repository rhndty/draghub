import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../models/event_registration_model.dart';
import '../../../models/race_result_model.dart';
import '../../../services/event_service.dart';
import '../../../services/telemetry_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';

class RaceTimingScreen extends StatefulWidget {
  const RaceTimingScreen({super.key});

  @override
  State<RaceTimingScreen> createState() => _RaceTimingScreenState();
}

class _RaceTimingScreenState extends State<RaceTimingScreen> {
  String? _eventId;
  String? _registrationId;
  int _lane = 1;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _TimingColors.surface,
      child: StreamBuilder<List<EventModel>>(
        stream: EventService().getEventsStream(),
        builder: (context, eventSnapshot) {
          final events = (eventSnapshot.data ?? const <EventModel>[])
              .where(
                (event) =>
                    event.status == 'ONGOING' || event.status == 'COMPLETED',
              )
              .toList();
          final event =
              _findEvent(events, _eventId) ??
              (events.isEmpty ? null : events.first);

          if (event == null) {
            return const _TimingEmptyState(
              icon: Icons.event_busy_outlined,
              title: 'Belum ada event race timing',
              message: 'Event ONGOING atau COMPLETED akan muncul di sini.',
            );
          }

          return StreamBuilder<List<EventRegistrationModel>>(
            stream: TelemetryService().getEligibleRegistrationsStream(
              event.eventId,
            ),
            builder: (context, riderSnapshot) {
              final riders =
                  riderSnapshot.data ?? const <EventRegistrationModel>[];
              final rider = _findRider(riders, _registrationId);

              return StreamBuilder<List<RaceResultModel>>(
                stream: TelemetryService().getResultsStream(event.eventId),
                builder: (context, resultSnapshot) {
                  final results =
                      resultSnapshot.data ?? const <RaceResultModel>[];
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      _TimingHero(event: event),
                      const SizedBox(height: 12),
                      if (events.length > 1) ...[
                        _EventSelector(
                          events: events,
                          selectedEvent: event,
                          onChanged: (value) => setState(() {
                            _eventId = value;
                            _registrationId = null;
                          }),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _LaneSelector(
                        lane: _lane,
                        onChanged: (value) => setState(() => _lane = value),
                      ),
                      const SizedBox(height: 12),
                      const _SensorStatusStrip(),
                      const SizedBox(height: 12),
                      if (riders.isEmpty)
                        const _TimingEmptyState(
                          icon: Icons.person_search_outlined,
                          title: 'Belum ada peserta eligible',
                          message: 'Peserta harus PAID, tidak ABSENT, dan PASSED untuk dapat dicatat.',
                        )
                      else ...[
                        _RiderSelector(
                          riders: riders,
                          selected: rider,
                          onChanged: (value) => setState(
                            () => _registrationId = value?.registrationId,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (rider == null)
                          const _SelectRiderHint()
                        else
                          _TimingForm(
                            key: ValueKey(
                              '${event.eventId}-${rider.registrationId}-$_lane',
                            ),
                            event: event,
                            rider: rider,
                            lane: _lane,
                          ),
                      ],
                      const SizedBox(height: 20),
                      _RankingPanel(results: results, riders: riders),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  EventModel? _findEvent(List<EventModel> events, String? id) {
    if (id == null) return null;
    for (final event in events) {
      if (event.eventId == id) return event;
    }
    return null;
  }

  EventRegistrationModel? _findRider(
    List<EventRegistrationModel> riders,
    String? id,
  ) {
    if (id == null) return null;
    for (final rider in riders) {
      if (rider.registrationId == id) return rider;
    }
    return null;
  }
}

class _TimingHero extends StatelessWidget {
  const _TimingHero({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) => _TimingPanel(
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _TimingColors.primaryFixed,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.timer_outlined,
            color: _TimingColors.primary,
            size: 24,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PENCATATAN HASIL WAKTU BALA',
                style: _TimingText.overline,
              ),
              const SizedBox(height: 3),
              Text(
                event.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _TimingText.heroTitle,
              ),
              const SizedBox(height: 3),
              Text(
                '${event.vehicleType} • Braket ${event.bracketSeconds.toStringAsFixed(3)} detik',
                style: _TimingText.body,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _EventStatusBadge(status: event.status),
      ],
    ),
  );
}

class _EventSelector extends StatelessWidget {
  const _EventSelector({
    required this.events,
    required this.selectedEvent,
    required this.onChanged,
  });

  final List<EventModel> events;
  final EventModel selectedEvent;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: selectedEvent.eventId,
    decoration: const InputDecoration(
      labelText: 'Pilih event race timing',
      prefixIcon: Icon(Icons.flag_outlined),
    ),
    items: events
        .map(
          (event) => DropdownMenuItem(
            value: event.eventId,
            child: Text(event.title, overflow: TextOverflow.ellipsis),
          ),
        )
        .toList(),
    onChanged: onChanged,
  );
}

class _LaneSelector extends StatelessWidget {
  const _LaneSelector({required this.lane, required this.onChanged});

  final int lane;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => _TimingPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('PEMILIH LINTASAN EKSEKUSI', style: _TimingText.overline),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: _LaneButton(
                label: 'LANE 01',
                caption: 'KIRI',
                selected: lane == 1,
                onTap: () => onChanged(1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _LaneButton(
                label: 'LANE 02',
                caption: 'KANAN',
                selected: lane == 2,
                onTap: () => onChanged(2),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SensorStatusStrip extends StatelessWidget {
  const _SensorStatusStrip();
  @override
  Widget build(BuildContext context) => _TimingPanel(
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _TimingColors.greenLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.sensors,
            color: _TimingColors.tertiary,
            size: 19,
          ),
        ),
        const SizedBox(width: 9),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('START GATE & FINISH 201M', style: _TimingText.sensorTitle),
              SizedBox(height: 2),
              Text(
                'TERSINKRONISASI • toleransi ±0.001s',
                style: _TimingText.sensorStatus,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(
            color: _TimingColors.surfaceHigh,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text('CH-4', style: _TimingText.technicalSmall),
        ),
      ],
    ),
  );
}

class _LaneButton extends StatelessWidget {
  const _LaneButton({
    required this.label,
    required this.caption,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String caption;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? _TimingColors.primaryContainer : _TimingColors.canvas,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Column(
          children: [
            Text(
              label,
              style: _TimingText.lane.copyWith(
                color: selected ? Colors.white : _TimingColors.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              caption,
              style: _TimingText.small.copyWith(
                color: selected ? Colors.white70 : _TimingColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RiderSelector extends StatelessWidget {
  const _RiderSelector({
    required this.riders,
    required this.selected,
    required this.onChanged,
  });

  final List<EventRegistrationModel> riders;
  final EventRegistrationModel? selected;
  final ValueChanged<EventRegistrationModel?> onChanged;

  @override
  Widget build(BuildContext context) => _TimingPanel(
    child: DropdownButtonFormField<EventRegistrationModel>(
      initialValue: selected,
      decoration: const InputDecoration(
        labelText: 'Peserta eligible untuk race timing',
        prefixIcon: Icon(Icons.person_search_outlined),
        helperText: 'PAID • tidak ABSENT • PASSED',
      ),
      items: riders
          .map(
            (rider) => DropdownMenuItem(
              value: rider,
              child: Text(
                '#${rider.assignedStartNumber ?? '-'} • ${rider.riderName}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
    ),
  );
}

class _SelectRiderHint extends StatelessWidget {
  const _SelectRiderHint();

  @override
  Widget build(BuildContext context) => const _TimingEmptyState(
    icon: Icons.touch_app_outlined,
    title: 'Pilih peserta terlebih dahulu',
    message: 'Kartu input RT/ET akan muncul setelah peserta dipilih.',
  );
}

class _TimingForm extends StatefulWidget {
  const _TimingForm({
    super.key,
    required this.event,
    required this.rider,
    required this.lane,
  });

  final EventModel event;
  final EventRegistrationModel rider;
  final int lane;

  @override
  State<_TimingForm> createState() => _TimingFormState();
}

class _TimingFormState extends State<_TimingForm> {
  final _rt = TextEditingController();
  final _et = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _rt.dispose();
    _et.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rt = double.tryParse(_rt.text.replaceAll(',', '.'));
    final et = double.tryParse(_et.text.replaceAll(',', '.'));
    final validInput = rt != null && et != null && rt >= 0 && et >= 0;
    final total = (rt ?? 0) + (et ?? 0);
    final status = !validInput
        ? 'INPUT REQUIRED'
        : total < widget.event.bracketSeconds
        ? 'BREAKOUT'
        : 'VALID';

    return _TimingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: _TimingColors.primary,
                child: Text(
                  '${widget.rider.assignedStartNumber ?? '-'}',
                  style: _TimingText.number,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.rider.riderName, style: _TimingText.rider),
                    Text(widget.rider.bikeName, style: _TimingText.body),
                  ],
                ),
              ),
              Text(
                'LANE ${widget.lane.toString().padLeft(2, '0')}',
                style: _TimingText.small,
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _TimingColors.canvas,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.traffic,
                  color: _TimingColors.tertiary,
                  size: 18,
                ),
                const SizedBox(width: 7),
                const Expanded(
                  child: Text(
                    'PRE-STAGE & STAGED SIAP',
                    style: _TimingText.stage,
                  ),
                ),
                Text(
                  'LANE ${widget.lane.toString().padLeft(2, '0')}',
                  style: _TimingText.technicalSmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          const Text('INPUT MANUAL WAKTU BALAP', style: _TimingText.section),
          const SizedBox(height: 4),
          const Text(
            'Masukkan hasil dari timekeeper secara manual.',
            style: _TimingText.body,
          ),
          const SizedBox(height: 12),
          _TimeInput(
            label: 'REACTION TIME (RT)',
            controller: _rt,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 10),
          _TimeInput(
            label: 'ELAPSED TIME (ET) • 201M',
            controller: _et,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _TimingColors.canvas,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              children: [
                const Text(
                  'KALKULASI OTOMATIS OFISIAL',
                  style: _TimingText.overline,
                ),
                const SizedBox(height: 2),
                Text(
                  '${total.toStringAsFixed(3)} DETIK',
                  style: _TimingText.total,
                ),
                Text(
                  'RT ${rt?.toStringAsFixed(3) ?? '-'} + ET ${et?.toStringAsFixed(3) ?? '-'}',
                  style: _TimingText.technical,
                ),
                const SizedBox(height: 7),
                _ResultStatus(status: status),
              ],
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving
                      ? null
                      : () => _save(RaceResultStatus.jumpStart),
                  icon: const Icon(Icons.flash_on, size: 17),
                  label: const Text('JUMP_START'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _save(RaceResultStatus.dnf),
                  icon: const Icon(Icons.flag_outlined, size: 17),
                  label: const Text('DNF'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            height: 49,
            child: FilledButton.icon(
              onPressed: _saving || !validInput ? null : () => _save(null),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Menyimpan...' : 'Simpan Hasil Resmi'),
            ),
          ),
          const SizedBox(height: 13),
          const Text(
            'TOMBOL PINTAS PELANGGARAN CEPAT',
            style: _TimingText.overline,
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: _ShortcutButton(
                  icon: Icons.warning_amber_outlined,
                  title: 'JUMP_START',
                  subtitle: 'False start',
                  onTap: _saving
                      ? null
                      : () => _save(RaceResultStatus.jumpStart),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ShortcutButton(
                  icon: Icons.cancel_outlined,
                  title: 'DNF',
                  subtitle: 'Tidak finish',
                  onTap: _saving ? null : () => _save(RaceResultStatus.dnf),
                  danger: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save(RaceResultStatus? special) async {
    final rt = double.tryParse(_rt.text.replaceAll(',', '.'));
    final et = double.tryParse(_et.text.replaceAll(',', '.'));
    if (special == null && (rt == null || et == null || rt < 0 || et < 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi RT dan ET dengan angka valid terlebih dahulu.'),
        ),
      );
      return;
    }
    final reaction = rt ?? 0;
    final elapsed = et ?? 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Konfirmasi hasil'),
        content: Text(
          '${widget.rider.riderName}\nLane ${widget.lane.toString().padLeft(2, '0')}\nRT ${reaction.toStringAsFixed(3)} + ET ${elapsed.toStringAsFixed(3)} = ${(reaction + elapsed).toStringAsFixed(3)} detik',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _saving = true);
    try {
      final service = TelemetryService();
      if (special == RaceResultStatus.jumpStart) {
        await service.saveJumpStart(
          eventId: widget.event.eventId,
          registrationId: widget.rider.registrationId,
          lane: widget.lane,
          reactionTime: reaction,
          elapsedTime: elapsed,
        );
      } else if (special == RaceResultStatus.dnf) {
        await service.saveDnf(
          eventId: widget.event.eventId,
          registrationId: widget.rider.registrationId,
          lane: widget.lane,
          reactionTime: reaction,
          elapsedTime: elapsed,
        );
      } else {
        await service.saveRaceResult(
          eventId: widget.event.eventId,
          registrationId: widget.rider.registrationId,
          lane: widget.lane,
          reactionTime: reaction,
          elapsedTime: elapsed,
          bracketSeconds: widget.event.bracketSeconds,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hasil balap berhasil disimpan.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _TimeInput extends StatelessWidget {
  const _TimeInput({
    required this.label,
    required this.controller,
    required this.onChanged,
  });
  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: _TimingText.overline),
      const SizedBox(height: 5),
      TextField(
        controller: controller,
        onChanged: (_) => onChanged(),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: _TimingText.input,
        decoration: const InputDecoration(
          hintText: '0.000',
          suffixText: 'detik',
        ),
      ),
    ],
  );
}

class _ShortcutButton extends StatelessWidget {
  const _ShortcutButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.all(10),
      alignment: Alignment.centerLeft,
      side: BorderSide(
        color: danger ? _TimingColors.primaryFixed : _TimingColors.surfaceHigh,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    child: Row(
      children: [
        Icon(
          icon,
          color: danger ? _TimingColors.primary : _TimingColors.onSurface,
          size: 19,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: _TimingText.shortcutTitle.copyWith(
                  color: danger
                      ? _TimingColors.primary
                      : _TimingColors.onSurface,
                ),
              ),
              Text(subtitle, style: _TimingText.small),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EventStatusBadge extends StatelessWidget {
  const _EventStatusBadge({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: status == 'COMPLETED'
          ? _TimingColors.surfaceHigh
          : _TimingColors.greenLight,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      status,
      style: _TimingText.small.copyWith(
        color: status == 'COMPLETED'
            ? _TimingColors.secondary
            : _TimingColors.tertiary,
      ),
    ),
  );
}

class _RankingPanel extends StatelessWidget {
  const _RankingPanel({required this.results, required this.riders});
  final List<RaceResultModel> results;
  final List<EventRegistrationModel> riders;

  @override
  Widget build(BuildContext context) {
    final validSorted = results
        .where((result) => result.isEligibleForPodium)
        .toList()
      ..sort((a, b) {
        final totalComparison = a.totalTime.compareTo(b.totalTime);
        if (totalComparison != 0) return totalComparison;
        return a.reactionTime.compareTo(b.reactionTime);
      });
    final excluded = results
        .where((result) => !result.isEligibleForPodium)
        .toList()
      ..sort((a, b) => a.totalTime.compareTo(b.totalTime));
    return _TimingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('KLASEMEN SEMENTARA', style: _TimingText.section),
          const SizedBox(height: 8),
          if (results.isEmpty)
            const Text(
              'Belum ada hasil waktu tersimpan.',
              style: _TimingText.body,
            )
          else ...[
            if (validSorted.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Belum ada hasil waktu VALID untuk kandidat podium.',
                  style: _TimingText.body,
                ),
              )
            else
              ...validSorted.asMap().entries.map((entry) {
                final result = entry.value;
                final rider = riders
                    .where((item) => item.registrationId == result.registrationId)
                    .firstOrNull;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: entry.key == 0
                            ? _TimingColors.primary
                            : _TimingColors.canvas,
                        child: Text(
                          '${entry.key + 1}',
                          style: _TimingText.number.copyWith(
                            color: entry.key == 0
                                ? Colors.white
                                : _TimingColors.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${rider?.assignedStartNumber ?? '-'} • ${rider?.riderName ?? result.registrationId}',
                          style: _TimingText.technical,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${result.totalTime.toStringAsFixed(3)}s',
                        style: _TimingText.technical,
                      ),
                    ],
                  ),
                );
              }),
            if (excluded.isNotEmpty) ...[
              const Divider(height: 16),
              const Text(
                'DISKUALIFIKASI BRAKET / PENALTI (TIDAK MASUK PODIUM)',
                style: _TimingText.overline,
              ),
              const SizedBox(height: 6),
              ...excluded.map((result) {
                final rider = riders
                    .where((item) => item.registrationId == result.registrationId)
                    .firstOrNull;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _TimingColors.errorLight,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          result.status == RaceResultStatus.breakout
                              ? 'BREAKOUT (DQ)'
                              : result.status.value,
                          style: _TimingText.status.copyWith(
                            color: _TimingColors.error,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${rider?.assignedStartNumber ?? '-'} • ${rider?.riderName ?? result.registrationId}',
                          style: _TimingText.body,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        result.status == RaceResultStatus.dnf
                            ? 'NO TIME'
                            : '${result.totalTime.toStringAsFixed(3)}s',
                        style: _TimingText.technical.copyWith(
                          color: _TimingColors.error,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ],
      ),
    );
  }
}

class _ResultStatus extends StatelessWidget {
  const _ResultStatus({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final danger =
        status == 'BREAKOUT' || status == 'JUMP_START' || status == 'DNF';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: danger ? _TimingColors.errorLight : _TimingColors.greenLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status,
        style: _TimingText.status.copyWith(
          color: danger ? _TimingColors.error : _TimingColors.tertiary,
        ),
      ),
    );
  }
}

class _TimingPanel extends StatelessWidget {
  const _TimingPanel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _TimingColors.surface,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [_TimingShadows.card],
    ),
    child: child,
  );
}

class _TimingEmptyState extends StatelessWidget {
  const _TimingEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: _TimingColors.canvas,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(icon, color: _TimingColors.secondary, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _TimingText.section),
              const SizedBox(height: 3),
              Text(message, style: _TimingText.body),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TimingColors {
  const _TimingColors._();
  static const surface = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFF0F3FF);
  static const surfaceHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const greenLight = Color(0xFFE9FBEF);
  static const error = Color(0xFFBA1A1A);
  static const errorLight = Color(0xFFFFF1F0);
  static const onSurface = Color(0xFF111C2D);
  static const muted = Color(0xFF5C3F40);
}

class _TimingText {
  const _TimingText._();
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .35,
    fontWeight: FontWeight.w700,
    color: _TimingColors.muted,
  );
  static const heroTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: _TimingColors.onSurface,
  );
  static const section = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _TimingColors.onSurface,
  );
  static const body = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    color: _TimingColors.muted,
  );
  static const sensorTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _TimingColors.onSurface,
  );
  static const sensorStatus = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _TimingColors.tertiary,
  );
  static const stage = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _TimingColors.tertiary,
  );
  static const technicalSmall = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _TimingColors.muted,
  );
  static const lane = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
  );
  static const small = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
  );
  static const rider = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _TimingColors.onSurface,
  );
  static const number = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const input = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 30,
    fontWeight: FontWeight.w700,
    color: _TimingColors.onSurface,
  );
  static const total = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    color: _TimingColors.primary,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: _TimingColors.onSurface,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
  );
  static const shortcutTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: _TimingColors.onSurface,
  );
}

class _TimingShadows {
  const _TimingShadows._();
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  );
}
