import 'package:flutter/material.dart';

import '../models/event_registration_model.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

/// Stitch-style boarding pass / Pit-Pass QR ticket.
class PitPassQrCard extends StatelessWidget {
  const PitPassQrCard({
    super.key,
    required this.registration,
    this.eventTitle,
    this.eventLocation,
    this.eventDate,
    this.bracketSeconds,
    this.isEventCompleted = false,
    this.memberName,
    this.qrBuilder,
  });

  final EventRegistrationModel registration;
  final String? eventTitle;
  final String? eventLocation;
  final DateTime? eventDate;
  final double? bracketSeconds;
  final bool isEventCompleted;
  final String? memberName;
  final Widget Function(BuildContext context, String data)? qrBuilder;

  String get _startNumber {
    final number = registration.assignedStartNumber;
    return number == null ? '#---' : '#${number.toString().padLeft(3, '0')}';
  }

  bool get _hasQr =>
      !isEventCompleted &&
      registration.paymentStatus == PaymentStatus.paid &&
      registration.assignedStartNumber != null &&
      registration.attendanceStatus != AttendanceStatus.absent;

  @override
  Widget build(BuildContext context) {
    final isAbsent = registration.attendanceStatus == AttendanceStatus.absent;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: _TicketColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [_TicketShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TicketAccent(number: _startNumber),
          Padding(
            padding: const EdgeInsets.all(16),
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
                          const Text(
                            'PEMBALAP RESMI',
                            style: _TicketText.smallLabel,
                          ),
                          Text(_displayName, style: _TicketText.riderName),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.groups,
                                size: 14,
                                color: _TicketColors.muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'DragHub Rider • ${registration.bikeName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _TicketText.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'NOMOR START',
                          style: _TicketText.startLabel,
                        ),
                        Text(_startNumber, style: _TicketText.startNumber),
                      ],
                    ),
                  ],
                ),
                if (eventTitle != null) ...[
                  const SizedBox(height: 12),
                  Text(eventTitle!, style: _TicketText.eventTitle),
                ],
                const SizedBox(height: 12),
                _TicketSpecs(
                  registration: registration,
                  eventLocation: eventLocation,
                  eventDate: eventDate,
                  bracketSeconds: bracketSeconds,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge(status: registration.paymentStatus.value),
                    StatusBadge(status: registration.attendanceStatus.value),
                    StatusBadge(status: registration.scrutineeringStatus.value),
                  ],
                ),
              ],
            ),
          ),
          const _PerforatedDivider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                _AttendanceStatus(
                  absent: isAbsent,
                  active: _hasQr,
                  completed: isEventCompleted,
                  checkedIn:
                      registration.attendanceStatus == AttendanceStatus.present,
                ),
                const SizedBox(height: 12),
                if (isEventCompleted)
                  const _TicketNotice(
                    text:
                        'Event telah selesai. Barcode Pit-Pass sudah tidak aktif dan tidak dapat digunakan lagi.',
                  )
                else if (_hasQr) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _TicketColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [_TicketShadows.qr],
                    ),
                    child:
                        qrBuilder?.call(context, registration.registrationId) ??
                        _QrFallback(data: registration.registrationId),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'KODE PIT: ${registration.registrationId}',
                    style: _TicketText.technical,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tunjukkan QR ini saat verifikasi kehadiran di paddock.',
                    textAlign: TextAlign.center,
                    style: _TicketText.bodySmall,
                  ),
                ] else
                  _TicketNotice(
                    text: isAbsent
                        ? 'Pendaftaran dicoret karena tidak hadir saat absensi ditutup. Barcode tidak berlaku.'
                        : 'Nomor start dan QR kehadiran tersedia setelah pembayaran terverifikasi lunas.',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _displayName {
    if (memberName != null && memberName!.trim().isNotEmpty) {
      return memberName!.trim();
    }
    final name = registration.riderName.trim();
    return name.isEmpty || name.toLowerCase() == 'pembalap' ? 'Anggota' : name;
  }
}

class _TicketAccent extends StatelessWidget {
  const _TicketAccent({required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: _TicketColors.primary,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(Icons.verified, size: 18, color: Colors.white),
              SizedBox(width: 6),
              Text(
                'OFFICIAL PIT-PASS • DRAG RACE 201M',
                style: _TicketText.accentLabel,
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text('HEAT 1', style: _TicketText.accentLabel),
          ),
        ],
      ),
    );
  }
}

class _TicketSpecs extends StatelessWidget {
  const _TicketSpecs({
    required this.registration,
    required this.eventLocation,
    required this.eventDate,
    this.bracketSeconds,
  });

  final EventRegistrationModel registration;
  final String? eventLocation;
  final DateTime? eventDate;
  final double? bracketSeconds;

  @override
  Widget build(BuildContext context) {
    final bracketText = bracketSeconds == null
        ? ''
        : ' • Braket ${bracketSeconds!.toStringAsFixed(bracketSeconds! == bracketSeconds!.roundToDouble() ? 0 : 1)} Detik';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _TicketColors.surfaceLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Spec(
                  label: 'KELAS BALAP',
                  value: '${registration.vehicleType}$bracketText',
                  technical: true,
                ),
              ),
              Expanded(
                child: _Spec(
                  label: 'MOTOR TERDAFTAR',
                  value: registration.bikeName,
                  detail:
                      'Piston ${registration.pistonDiameterMm.toStringAsFixed(1)} mm',
                  technical: true,
                ),
              ),
            ],
          ),
          if (eventLocation != null || eventDate != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: _TicketColors.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${_formatDate(eventDate)}${eventLocation == null ? '' : ' • $eventLocation'}',
                    style: _TicketText.bodySmallOnSurface,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec({
    required this.label,
    required this.value,
    this.detail,
    this.technical = false,
  });

  final String label;
  final String value;
  final String? detail;
  final bool technical;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _TicketText.smallLabel),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: technical ? _TicketText.technical : _TicketText.bodyMedium,
        ),
        if (detail != null) Text(detail!, style: _TicketText.bodySmall),
      ],
    );
  }
}

class _AttendanceStatus extends StatelessWidget {
  const _AttendanceStatus({
    required this.absent,
    required this.active,
    this.completed = false,
    this.checkedIn = false,
  });

  final bool absent;
  final bool active;
  final bool completed;
  final bool checkedIn;

  @override
  Widget build(BuildContext context) {
    final color = completed
        ? _TicketColors.surfaceLow
        : absent
        ? _TicketColors.rejectedLight
        : _TicketColors.tertiaryFixed;
    final iconColor = completed
        ? _TicketColors.muted
        : absent
        ? _TicketColors.rejected
        : _TicketColors.tertiary;
    final text = completed
        ? 'EVENT SELESAI • BARCODE NONAKTIF'
        : absent
        ? 'TIDAK HADIR'
        : checkedIn
        ? 'STATUS: SUDAH CHECK-IN'
        : active
        ? 'STATUS: BELUM CHECK-IN (BERLAKU)'
        : 'MENUNGGU PEMBAYARAN';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            completed
                ? Icons.lock_clock
                : absent
                ? Icons.cancel
                : Icons.circle,
            size: 12,
            color: iconColor,
          ),
          const SizedBox(width: 6),
          Text(text, style: _TicketText.status),
        ],
      ),
    );
  }
}

class _PerforatedDivider extends StatelessWidget {
  const _PerforatedDivider();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          Container(
            width: 12,
            decoration: const BoxDecoration(
              color: _TicketColors.surface,
              borderRadius: BorderRadius.horizontal(right: Radius.circular(12)),
            ),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Divider(color: _TicketColors.outlineVariant, thickness: 1),
            ),
          ),
          Container(
            width: 12,
            decoration: const BoxDecoration(
              color: _TicketColors.surface,
              borderRadius: BorderRadius.horizontal(left: Radius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketNotice extends StatelessWidget {
  const _TicketNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _TicketColors.surfaceLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: _TicketText.bodySmall,
      ),
    );
  }
}

class _QrFallback extends StatelessWidget {
  const _QrFallback({required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 176,
      height: 176,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.qr_code_2,
            size: 112,
            color: _TicketColors.onSurface,
          ),
          Text(data, style: _TicketText.smallLabel),
        ],
      ),
    );
  }
}

String _formatDate(DateTime? date) {
  if (date == null) return 'Jadwal event terlampir';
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
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _TicketColors {
  const _TicketColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceLow = Color(0xFFF0F3FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const tertiary = Color(0xFF006847);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const onSurface = Color(0xFF111C2D);
  static const muted = Color(0xFF5C3F40);
  static const outlineVariant = Color(0xFFE5BDBE);
  static const rejected = Color(0xFF93000A);
  static const rejectedLight = Color(0xFFFFDAD6);
}

class _TicketText {
  const _TicketText._();

  static const accentLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    color: Colors.white,
  );
  static const smallLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _TicketColors.muted,
  );
  static const startLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _TicketColors.primaryContainer,
  );
  static const startNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 36,
    height: 44 / 36,
    fontWeight: FontWeight.w700,
    color: _TicketColors.primaryContainer,
  );
  static const riderName = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    color: _TicketColors.onSurface,
  );
  static const eventTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _TicketColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _TicketColors.muted,
  );
  static const bodySmallOnSurface = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _TicketColors.onSurface,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _TicketColors.onSurface,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _TicketColors.onSurface,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _TicketColors.onSurface,
  );
}

class _TicketShadows {
  const _TicketShadows._();
  static const card = BoxShadow(
    color: Color(0x14000000),
    blurRadius: 8,
    offset: Offset(0, 3),
  );
  static const qr = BoxShadow(
    color: Color(0x14000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  );
}
