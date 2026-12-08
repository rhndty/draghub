import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../models/event_model.dart';
import '../../../services/attendance_service.dart';
import '../../../services/event_service.dart';
import '../../../theme/app_theme.dart';

class SekretarisAttendanceScreen extends StatefulWidget {
  const SekretarisAttendanceScreen({super.key});

  @override
  State<SekretarisAttendanceScreen> createState() =>
      _SekretarisAttendanceScreenState();
}

class _SekretarisAttendanceScreenState
    extends State<SekretarisAttendanceScreen> {
  final _attendanceService = AttendanceService();
  final _eventService = EventService();
  final _registrationCode = TextEditingController();
  late final Stream<List<EventModel>> _eventsStream;

  String? _eventId;
  String _filter = 'ALL';
  bool _processing = false;
  Map<String, dynamic>? _lastCheckedIn;

  @override
  void initState() {
    super.initState();
    _eventsStream = _eventService.getEventsStream();
  }

  @override
  void dispose() {
    _registrationCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EventModel>>(
      stream: _eventsStream,
      builder: (context, eventSnapshot) {
        final events = eventSnapshot.data ?? const <EventModel>[];
        EventModel? event;
        for (final candidate in events) {
          if (candidate.eventId == _eventId) event = candidate;
        }
        event ??= events.where((item) => item.status == 'ONGOING').firstOrNull;
        event ??= events.isEmpty ? null : events.first;
        final currentEvent = event;
        if (currentEvent != null && _eventId != currentEvent.eventId) {
          _eventId = currentEvent.eventId;
        }
        final canCheckIn =
            currentEvent?.status == 'ONGOING' &&
            currentEvent?.attendanceClosedAt == null;

        return Column(
          children: [
            if (currentEvent == null)
              const Expanded(child: _NoEventState())
            else ...[
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: _EventPicker(
                        events: events,
                        selectedEventId: currentEvent.eventId,
                        onChanged: (value) => setState(() {
                          _eventId = value;
                          _lastCheckedIn = null;
                        }),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: StreamBuilder<List<Map<String, dynamic>>>(
                        stream: _attendanceService.getPaidRegistrationsStream(
                          currentEvent.eventId,
                        ),
                        builder: (context, snapshot) {
                          final registrations =
                              snapshot.data ?? const <Map<String, dynamic>>[];
                          final present = registrations
                              .where(
                                (item) => item['attendanceStatus'] == 'PRESENT',
                              )
                              .length;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _OperationalBanner(
                                event: currentEvent,
                                totalPaid: registrations.length,
                                present: present,
                              ),
                              const SizedBox(height: 18),
                              _ScannerPanel(
                                enabled: canCheckIn && !_processing,
                                controller: _registrationCode,
                                processing: _processing,
                                onCheckIn: () => _checkIn(registrations),
                                onScan: () => _scanAndCheckIn(registrations),
                              ),
                              if (_lastCheckedIn != null) ...[
                                const SizedBox(height: 10),
                                _ScanResultCard(data: _lastCheckedIn!),
                              ],
                              const SizedBox(height: 18),
                              _AttendanceList(
                                source: registrations,
                                filter: _filter,
                                totalPaid: registrations.length,
                                present: present,
                                onFilterChanged: (value) =>
                                    setState(() => _filter = value),
                              ),
                              const SizedBox(height: 18),
                              _CloseGatePanel(
                                enabled: canCheckIn && !_processing,
                                pendingCount: registrations
                                    .where(
                                      (item) =>
                                          item['attendanceStatus'] == 'PENDING',
                                    )
                                    .length,
                                onClose: () =>
                                    _confirmClose(currentEvent, registrations),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _checkIn(List<Map<String, dynamic>> currentRegistrations) async {
    final registrationId = _registrationCode.text.trim();
    if (registrationId.isEmpty) {
      _message(
        'Masukkan atau pindai kode registrasi terlebih dahulu.',
        error: true,
      );
      return;
    }
    setState(() => _processing = true);
    try {
      final scanDetails = await _attendanceService.getRegistrationScanDetails(
        registrationId,
      );
      await _attendanceService.checkInRider(registrationId);
      _registrationCode.clear();
      if (mounted) {
        setState(() {
          _lastCheckedIn = {...scanDetails, 'attendanceStatus': 'PRESENT'};
        });
      }
      _message('Check-in paddock berhasil dicatat.');
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _scanAndCheckIn(
    List<Map<String, dynamic>> currentRegistrations,
  ) async {
    if (_processing) return;
    final scannedCode = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(builder: (_) => const _QrScannerScreen()),
    );
    if (!mounted || scannedCode == null || scannedCode.trim().isEmpty) return;
    _registrationCode.text = scannedCode.trim();
    await _checkIn(currentRegistrations);
  }

  Future<void> _confirmClose(
    EventModel event,
    List<Map<String, dynamic>> currentRegistrations,
  ) async {
    final pending = currentRegistrations
        .where((item) => item['attendanceStatus'] == 'PENDING')
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        icon: const Icon(Icons.warning_amber, color: _AttendanceColors.primary),
        title: const Text('Tutup Verifikasi Kehadiran?'),
        content: Text(
          '$pending pembalap PAID yang belum hadir akan dicatat ABSENT dan dicoret dari heat ini. Nomor start peserta lain tidak akan digeser. Aksi ini final.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _AttendanceColors.primaryContainer,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tutup Gerbang'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _processing = true);
    try {
      final absentCount = await _attendanceService.closeAttendance(
        event.eventId,
      );
      _message('Gerbang ditutup. $absentCount peserta dicatat ABSENT.');
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error
            ? _AttendanceColors.error
            : _AttendanceColors.tertiary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _EventPicker extends StatelessWidget {
  const _EventPicker({
    required this.events,
    required this.selectedEventId,
    required this.onChanged,
  });
  final List<EventModel> events;
  final String selectedEventId;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: selectedEventId,
    decoration: const InputDecoration(labelText: 'Event untuk absensi paddock'),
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

class _OperationalBanner extends StatelessWidget {
  const _OperationalBanner({
    required this.event,
    required this.totalPaid,
    required this.present,
  });
  final EventModel event;
  final int totalPaid;
  final int present;
  @override
  Widget build(BuildContext context) {
    final fraction = totalPaid == 0 ? 0.0 : present / totalPaid;
    final open = event.status == 'ONGOING' && event.attendanceClosedAt == null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _AttendanceColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_AttendanceShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: open
                      ? _AttendanceColors.primaryContainer
                      : _AttendanceColors.tertiary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'OPERASIONAL HARI-H',
                  style: _AttendanceText.sectionLabel,
                ),
              ),
              Flexible(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 170),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _AttendanceColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${event.location} • 201M',
                    style: _AttendanceText.trackBadge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Text(
                  'Total Kuota Lunas:',
                  style: _AttendanceText.bodyMedium,
                ),
              ),
              Flexible(
                child: Text(
                  '$present/$totalPaid Pembalap Hadir',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _AttendanceText.technicalPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 8,
              color: _AttendanceColors.primaryContainer,
              backgroundColor: _AttendanceColors.surfaceContainer,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kehadiran Paddock Gate: ${(fraction * 100).round()}%',
                style: _AttendanceText.smallMuted,
              ),
              Text(
                open
                    ? 'Event ONGOING'
                    : event.attendanceClosedAt != null
                    ? 'Gerbang Ditutup'
                    : 'Event Belum Dimulai',
                style: _AttendanceText.smallMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScannerPanel extends StatelessWidget {
  const _ScannerPanel({
    required this.enabled,
    required this.controller,
    required this.processing,
    required this.onCheckIn,
    required this.onScan,
  });
  final bool enabled;
  final TextEditingController controller;
  final bool processing;
  final VoidCallback onCheckIn;
  final VoidCallback onScan;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(
                Icons.qr_code_scanner,
                size: 20,
                color: _AttendanceColors.primaryContainer,
              ),
              SizedBox(width: 6),
              Text(
                'Viewfinder Paddock Gate',
                style: _AttendanceText.sectionTitle,
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: enabled ? onScan : null,
            icon: const Icon(Icons.camera_alt_outlined, size: 16),
            label: const Text('Buka Kamera'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _AttendanceColors.primaryContainer,
              side: const BorderSide(color: _AttendanceColors.primaryContainer),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Container(
        width: double.infinity,
        height: 220,
        decoration: BoxDecoration(
          color: _AttendanceColors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: SizedBox(
            width: 190,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.center_focus_weak,
                  size: 64,
                  color: Color(0x668C3547),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  child: _Corner(top: true, left: true),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: _Corner(top: true, left: false),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  child: _Corner(top: false, left: true),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: _Corner(top: false, left: false),
                ),
                Container(
                  height: 2,
                  width: 170,
                  color: _AttendanceColors.primaryContainer.withValues(
                    alpha: .75,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: enabled ? onScan : null,
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Scan QR dengan Kamera'),
          style: FilledButton.styleFrom(
            backgroundColor: _AttendanceColors.primaryContainer,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 46),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: _AttendanceColors.surface,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [_AttendanceShadows.small],
        ),
        child: const Text(
          'Arahkan kamera ke QR Pit-Pass Pembalap atau masukkan ID registrasi',
          textAlign: TextAlign.center,
          style: _AttendanceText.bodySmall,
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              onSubmitted: (_) => enabled ? onCheckIn() : null,
              decoration: const InputDecoration(
                labelText: 'ID Registrasi / Kode Pit-Pass',
                prefixIcon: Icon(Icons.confirmation_number),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: enabled ? onCheckIn : null,
              child: processing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Check-In'),
            ),
          ),
        ],
      ),
    ],
  );
}

class _QrScannerScreen extends StatefulWidget {
  const _QrScannerScreen();

  @override
  State<_QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<_QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDetection(BarcodeCapture capture) {
    if (_handled) return;
    final code = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    if (code.isEmpty) return;
    _handled = true;
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: const Text('Scan QR Pit-Pass'),
      actions: [
        IconButton(
          onPressed: () => _controller.toggleTorch(),
          tooltip: 'Lampu kamera',
          icon: const Icon(Icons.flash_on),
        ),
      ],
    ),
    body: Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(controller: _controller, onDetect: _handleDetection),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: _AttendanceColors.primaryContainer,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
        const Positioned(
          left: 24,
          right: 24,
          bottom: 30,
          child: Text(
            'Arahkan kamera ke QR Pit-Pass pembalap',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
        ),
      ],
    ),
  );
}

class _Corner extends StatelessWidget {
  const _Corner({required this.top, required this.left});
  final bool top, left;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 28,
    height: 28,
    child: CustomPaint(
      painter: _CornerPainter(top: top, left: left),
    ),
  );
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter({required this.top, required this.left});
  final bool top, left;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _AttendanceColors.primaryContainer
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final x = left ? 0.0 : size.width;
    final y = top ? 0.0 : size.height;
    final dx = left ? 1.0 : -1.0;
    final dy = top ? 1.0 : -1.0;
    canvas.drawLine(Offset(x, y), Offset(x + dx * size.width, y), paint);
    canvas.drawLine(Offset(x, y), Offset(x, y + dy * size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) => false;
}

class _ScanResultCard extends StatelessWidget {
  const _ScanResultCard({required this.data});
  final Map<String, dynamic> data;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: const BoxDecoration(
      color: _AttendanceColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_AttendanceShadows.card],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.verified,
              color: _AttendanceColors.tertiary,
              size: 18,
            ),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'SCAN BERHASIL (VALID)',
                style: _AttendanceText.successLabel,
              ),
            ),
            Text(
              (data['attendanceStatus'] ?? 'PRESENT').toString(),
              style: _AttendanceText.successLabel,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '#${(data['assignedStartNumber'] ?? '-').toString().padLeft(3, '0')} • ${data['riderName'] ?? 'Pembalap'}',
          style: _AttendanceText.resultTitle,
        ),
        Text(
          '${data['bikeName'] ?? 'Motor'} • ${data['vehicleType'] ?? '-'}',
          style: _AttendanceText.bodySmall,
        ),
        const SizedBox(height: 8),
        _ScanDetailRow(
          icon: Icons.event_outlined,
          label: 'Event',
          value: data['eventTitle']?.toString() ?? '-',
        ),
        _ScanDetailRow(
          icon: Icons.location_on_outlined,
          label: 'Lokasi',
          value: data['eventLocation']?.toString() ?? '-',
        ),
        _ScanDetailRow(
          icon: Icons.payments_outlined,
          label: 'Pembayaran',
          value:
              '${data['paymentStatus'] ?? 'PAID'} • Scrut ${data['scrutineeringStatus'] ?? 'PENDING'}',
        ),
      ],
    ),
  );
}

class _ScanDetailRow extends StatelessWidget {
  const _ScanDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: _AttendanceColors.secondary),
        const SizedBox(width: 6),
        SizedBox(
          width: 72,
          child: Text(label, style: _AttendanceText.smallMuted),
        ),
        Expanded(child: Text(value, style: _AttendanceText.bodyMedium)),
      ],
    ),
  );
}

class _AttendanceList extends StatelessWidget {
  const _AttendanceList({
    required this.source,
    required this.filter,
    required this.totalPaid,
    required this.present,
    required this.onFilterChanged,
  });
  final List<Map<String, dynamic>> source;
  final String filter;
  final int totalPaid;
  final int present;
  final ValueChanged<String> onFilterChanged;
  @override
  Widget build(BuildContext context) {
    final filtered = source
        .where((item) => filter == 'ALL' || item['attendanceStatus'] == filter)
        .toList();
    final pending = source
        .where((item) => item['attendanceStatus'] == 'PENDING')
        .length;
    final absent = source
        .where((item) => item['attendanceStatus'] == 'ABSENT')
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              'Daftar Kehadiran Paddock',
              style: _AttendanceText.sectionTitle,
            ),
            Text('Update Real-time', style: _AttendanceText.smallMuted),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: _AttendanceColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [_AttendanceShadows.small],
          ),
          child: Row(
            children: [
              _AttendanceTab(
                label: 'Semua',
                count: totalPaid,
                selected: filter == 'ALL',
                onTap: () => onFilterChanged('ALL'),
              ),
              _AttendanceTab(
                label: 'Hadir',
                count: present,
                selected: filter == 'PRESENT',
                onTap: () => onFilterChanged('PRESENT'),
              ),
              _AttendanceTab(
                label: 'Belum Hadir',
                count: pending,
                selected: filter == 'PENDING',
                onTap: () => onFilterChanged('PENDING'),
              ),
              _AttendanceTab(
                label: 'Absent',
                count: absent,
                selected: filter == 'ABSENT',
                onTap: () => onFilterChanged('ABSENT'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _AttendanceMetric(
                value: present.toString(),
                label: 'Hadir di Paddock',
                icon: Icons.how_to_reg,
                color: _AttendanceColors.tertiary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _AttendanceMetric(
                value: pending.toString().padLeft(2, '0'),
                label: 'Belum Check-In',
                icon: Icons.pending_actions,
                color: _AttendanceColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            color: _AttendanceColors.surface,
            borderRadius: BorderRadius.all(Radius.circular(12)),
            boxShadow: [_AttendanceShadows.small],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text(
                    'AKTIVITAS GERBANG TERBARU',
                    style: _AttendanceText.listHeader,
                  ),
                  Text('Update Live', style: _AttendanceText.smallMuted),
                ],
              ),
              const SizedBox(height: 8),
              if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Tidak ada peserta pada filter ini.',
                    style: _AttendanceText.bodySmall,
                  ),
                )
              else
                ...filtered.map((item) => _AttendanceRiderRow(item: item)),
            ],
          ),
        ),
      ],
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        decoration: BoxDecoration(
          color: selected
              ? _AttendanceColors.surfaceContainerHigh
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _AttendanceText.tab.copyWith(
                color: selected
                    ? _AttendanceColors.primary
                    : _AttendanceColors.onSurfaceVariant,
              ),
            ),
            Text('$count', style: _AttendanceText.smallMuted),
          ],
        ),
      ),
    ),
  );
}

class _AttendanceMetric extends StatelessWidget {
  const _AttendanceMetric({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });
  final String value, label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: const BoxDecoration(
      color: _AttendanceColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_AttendanceShadows.small],
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: color.withValues(alpha: .12),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: _AttendanceText.metric.copyWith(color: color)),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _AttendanceText.smallMuted,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AttendanceRiderRow extends StatelessWidget {
  const _AttendanceRiderRow({required this.item});
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) {
    final status = item['attendanceStatus']?.toString() ?? 'PENDING';
    final number = (item['assignedStartNumber'] ?? '-').toString();
    final present = status == 'PRESENT';
    final absent = status == 'ABSENT';
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: _AttendanceColors.surfaceContainerLow.withValues(alpha: .65),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: present
                  ? _AttendanceColors.primaryFixed
                  : _AttendanceColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(
              number.padLeft(3, '0'),
              style: _AttendanceText.raceNumber,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['riderName']?.toString() ?? 'Pembalap',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _AttendanceText.riderName,
                ),
                Text(
                  item['bikeName']?.toString() ?? 'Motor',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _AttendanceText.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          _AttendanceStatusPill(
            label: present
                ? 'Lolos Gate'
                : absent
                ? 'Absent'
                : 'Belum Hadir',
            present: present,
            absent: absent,
          ),
        ],
      ),
    );
  }
}

class _AttendanceStatusPill extends StatelessWidget {
  const _AttendanceStatusPill({
    required this.label,
    required this.present,
    required this.absent,
  });
  final String label;
  final bool present, absent;
  @override
  Widget build(BuildContext context) {
    final color = present
        ? _AttendanceColors.tertiary
        : absent
        ? _AttendanceColors.error
        : _AttendanceColors.primary;
    final bg = present
        ? _AttendanceColors.tertiaryFixed
        : absent
        ? _AttendanceColors.errorContainer
        : _AttendanceColors.primaryFixed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: _AttendanceText.status.copyWith(color: color)),
    );
  }
}

class _CloseGatePanel extends StatelessWidget {
  const _CloseGatePanel({
    required this.enabled,
    required this.pendingCount,
    required this.onClose,
  });
  final bool enabled;
  final int pendingCount;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: const BoxDecoration(
      color: _AttendanceColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_AttendanceShadows.small],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: _AttendanceColors.primaryFixed,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning,
                size: 18,
                color: _AttendanceColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Peringatan Penutupan Gerbang',
                    style: _AttendanceText.sectionTitle,
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Peserta lunas yang belum hadir setelah gerbang ditutup otomatis dinyatakan ABSENT. Nomor start peserta lain tidak digeser.',
                    style: _AttendanceText.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: enabled ? onClose : null,
            icon: const Icon(Icons.lock),
            label: const Text('Tutup Verifikasi Kehadiran'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _AttendanceColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            enabled
                ? '$pendingCount peserta belum check-in'
                : 'Verifikasi ditutup atau event belum ONGOING',
            style: _AttendanceText.smallMuted,
          ),
        ),
      ],
    ),
  );
}

class _NoEventState extends StatelessWidget {
  const _NoEventState();
  @override
  Widget build(BuildContext context) => const Center(
    child: Text(
      'Belum ada event untuk absensi.',
      style: _AttendanceText.bodySmall,
    ),
  );
}

class _AttendanceColors {
  const _AttendanceColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainer = Color(0xFFE7EEFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _AttendanceText {
  const _AttendanceText._();
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _AttendanceColors.onSurface,
  );
  static const sectionLabel = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _AttendanceColors.onSurface,
  );
  static const trackBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _AttendanceColors.secondary,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _AttendanceColors.onSurfaceVariant,
  );
  static const technicalPrimary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: .28,
    fontWeight: FontWeight.w700,
    color: _AttendanceColors.primary,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w600,
    color: _AttendanceColors.onSurfaceVariant,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _AttendanceColors.onSurfaceVariant,
  );
  static const successLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _AttendanceColors.tertiary,
  );
  static const resultTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: _AttendanceColors.onSurface,
  );
  static const tab = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w600,
  );
  static const metric = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 32,
    height: 36 / 32,
    fontWeight: FontWeight.w700,
  );
  static const listHeader = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: .24,
    fontWeight: FontWeight.w700,
    color: _AttendanceColors.onSurface,
  );
  static const raceNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _AttendanceColors.primary,
  );
  static const riderName = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: _AttendanceColors.onSurface,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
  );
}

class _AttendanceShadows {
  const _AttendanceShadows._();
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
