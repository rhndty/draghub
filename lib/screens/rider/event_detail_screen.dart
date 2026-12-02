import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/event_model.dart';
import '../../models/event_registration_model.dart';
import '../../services/registration_service.dart';
import '../../theme/app_theme.dart';
import 'payment_upload_screen.dart';
import 'register_event_screen.dart';
import 'ticket_screen.dart';

class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key, required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _StitchColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _DetailTopBar(),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  key: const PageStorageKey<String>('event-detail-body'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PosterHeader(
                          event: event,
                          onBack: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(height: 16),
                        _EventInformation(event: event),
                        const SizedBox(height: 16),
                        _LocationMapCard(event: event),
                        const SizedBox(height: 16),
                        _RegulationCard(event: event),
                        const SizedBox(height: 16),
                        const _ScrutineeringCard(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: StreamBuilder<EventRegistrationModel?>(
        stream: RegistrationService().getMyRegistrationForEventStream(
          event.eventId,
        ),
        builder: (context, snapshot) {
          final registration = snapshot.data;
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData;
          return _EventActionBar(
            event: event,
            registration: registration,
            loading: isLoading,
          );
        },
      ),
    );
  }
}

class _EventActionBar extends StatelessWidget {
  const _EventActionBar({
    required this.event,
    required this.registration,
    required this.loading,
  });

  final EventModel event;
  final EventRegistrationModel? registration;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final isPending = registration?.paymentStatus == PaymentStatus.pending;
    final isPaid = registration?.paymentStatus == PaymentStatus.paid;
    final isRejected = registration?.paymentStatus == PaymentStatus.rejected;
    final quotaFull = event.quota <= 0 || event.remainingQuota <= 0;
    final closed = event.status != 'PUBLISHED';
    final needsRegistration = registration == null && !closed && !quotaFull;
    final reuploadAvailable = isRejected && !closed && !quotaFull;

    final String label;
    final IconData icon;
    final VoidCallback? action;
    if (loading) {
      label = 'Memuat Status Pembayaran...';
      icon = Icons.hourglass_top;
      action = null;
    } else if (isPending) {
      label = 'Menunggu Verifikasi • Lihat Tiket';
      icon = Icons.confirmation_number_outlined;
      action = () => _openTickets(context);
    } else if (isPaid) {
      label = 'Sudah Terdaftar • Lihat Pit-Pass QR';
      icon = Icons.qr_code;
      action = () => _openTickets(context);
    } else if (isRejected) {
      label = reuploadAvailable
          ? 'Unggah Ulang Bukti Bayar'
          : 'Pendaftaran Ditutup';
      icon = Icons.upload_file;
      action = reuploadAvailable ? () => _openPaymentUpload(context) : null;
    } else if (quotaFull) {
      label = 'Kuota Penuh';
      icon = Icons.block;
      action = null;
    } else if (closed) {
      label = 'Pendaftaran Ditutup';
      icon = Icons.lock_outline;
      action = null;
    } else if (needsRegistration) {
      label = 'Lanjut ke Pembayaran';
      icon = Icons.payment;
      action = () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => RegisterEventScreen(event: event),
        ),
      );
    } else {
      label = 'Pendaftaran Tidak Tersedia';
      icon = Icons.lock_outline;
      action = null;
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Color(0xF2FFFFFF),
          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
          boxShadow: [_StitchShadows.sticky],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: action,
            icon: Icon(icon, size: 20),
            label: Text(label, textAlign: TextAlign.center),
            style: ElevatedButton.styleFrom(
              backgroundColor: _StitchColors.primaryContainer,
              foregroundColor: _StitchColors.onPrimary,
              disabledBackgroundColor: _StitchColors.surfaceContainerHigh,
              disabledForegroundColor: _StitchColors.onSurfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: _StitchTextStyles.button,
              elevation: 2,
            ),
          ),
        ),
      ),
    );
  }

  void _openTickets(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const TicketScreen()),
    );
  }

  void _openPaymentUpload(BuildContext context) {
    final currentRegistration = registration;
    if (currentRegistration == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PaymentUploadScreen(
          event: event,
          registration: currentRegistration,
        ),
      ),
    );
  }
}

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xE6FFFFFF),
        boxShadow: [_StitchShadows.topBar],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Kembali',
            style: IconButton.styleFrom(
              backgroundColor: _StitchColors.surfaceContainerLowest,
              foregroundColor: _StitchColors.onSurface,
              shape: const CircleBorder(),
              elevation: 1,
            ),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('DETAIL EVENT', style: _StitchTextStyles.topTitle),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _StitchColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              size: 18,
              color: _StitchColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterHeader extends StatelessWidget {
  const _PosterHeader({required this.event, required this.onBack});

  final EventModel event;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final image = event.imageUrl.trim().isEmpty
        ? const ColoredBox(
            color: _StitchColors.surfaceContainerLow,
            child: Center(
              child: Icon(
                Icons.sports_motorsports,
                size: 64,
                color: _StitchColors.onSurfaceVariant,
              ),
            ),
          )
        : Image.network(
            event.imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: _StitchColors.surfaceContainerLow,
              child: Center(
                child: Icon(
                  Icons.sports_motorsports,
                  size: 64,
                  color: _StitchColors.onSurfaceVariant,
                ),
              ),
            ),
          );

    return SizedBox(
      height: 208,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x33111C2D)],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: IconButton(
                onPressed: onBack,
                tooltip: 'Kembali',
                style: IconButton.styleFrom(
                  backgroundColor: _StitchColors.surfaceContainerLowest,
                  foregroundColor: _StitchColors.onSurface,
                  shape: const CircleBorder(),
                  elevation: 2,
                ),
                icon: const Icon(Icons.arrow_back, size: 20),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xE6FFFFFF),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [_StitchShadows.small],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.verified,
                      size: 16,
                      color: _StitchColors.primaryContainer,
                    ),
                    SizedBox(width: 4),
                    Text('RESMI IMI', style: _StitchTextStyles.official),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventInformation extends StatelessWidget {
  const _EventInformation({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final progress = event.quota <= 0
        ? 0.0
        : (event.registeredCount / event.quota).clamp(0.0, 1.0);

    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StatusBadge(status: event.status),
              const Text(
                '201M • NIGHT RACE',
                style: _StitchTextStyles.smallMuted,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(event.title, style: _StitchTextStyles.eventTitle),
          const SizedBox(height: 8),
          _InfoLine(
            icon: Icons.calendar_today,
            text: '${_date(event.eventDate)} • Paddock 14:00 WIB',
          ),
          const SizedBox(height: 4),
          _InfoLine(icon: Icons.location_on, text: event.location),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BIAYA PENDAFTARAN',
                      style: _StitchTextStyles.smallMuted,
                    ),
                    Text(
                      _currency(event.registrationFee),
                      style: _StitchTextStyles.price,
                    ),
                  ],
                ),
              ),
              const Text(
                'Termasuk Asuransi & Timing',
                style: _StitchTextStyles.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _StitchColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Kuota Pendaftar',
                      style: _StitchTextStyles.labelMedium,
                    ),
                    Text.rich(
                      TextSpan(
                        text: 'Tersisa ',
                        children: [
                          TextSpan(
                            text: '${event.remainingQuota}',
                            style: _StitchTextStyles.technicalPrimary,
                          ),
                          const TextSpan(text: ' dari '),
                          TextSpan(
                            text: '${event.quota}',
                            style: _StitchTextStyles.technical,
                          ),
                          const TextSpan(text: ' Kuota'),
                        ],
                      ),
                      style: _StitchTextStyles.bodySmallOnSurface,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: _StitchColors.surfaceContainerHigh,
                    color: _StitchColors.primaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationMapCard extends StatelessWidget {
  const _LocationMapCard({required this.event});
  final EventModel event;

  Future<void> _openNavigation() async {
    final destination = event.latitude != null && event.longitude != null
        ? '${event.latitude},${event.longitude}'
        : event.location;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final hasCoordinates = event.latitude != null && event.longitude != null;
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                color: _StitchColors.primaryContainer,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Lokasi Sirkuit',
                  style: _StitchTextStyles.labelMedium,
                ),
              ),
              Text('OpenStreetMap', style: _StitchTextStyles.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          Text(event.location, style: _StitchTextStyles.bodySmall),
          const SizedBox(height: 10),
          if (hasCoordinates)
            SizedBox(
              height: 190,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(event.latitude!, event.longitude!),
                    initialZoom: 14.5,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.draghub.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(event.latitude!, event.longitude!),
                          width: 46,
                          height: 46,
                          child: const Icon(
                            Icons.location_pin,
                            color: _StitchColors.primaryContainer,
                            size: 44,
                          ),
                        ),
                      ],
                    ),
                    RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution('OpenStreetMap contributors'),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              height: 110,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _StitchColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Center(
                child: Text(
                  'Koordinat peta belum tersedia.',
                  style: _StitchTextStyles.bodySmall,
                ),
              ),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openNavigation,
              icon: const Icon(Icons.directions_outlined),
              label: const Text('Navigasi ke Sirkuit'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegulationCard extends StatelessWidget {
  const _RegulationCard({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Row(
                children: [
                  Icon(
                    Icons.tune,
                    size: 20,
                    color: _StitchColors.primaryContainer,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Regulasi Kelas Tunggal',
                    style: _StitchTextStyles.sectionTitle,
                  ),
                ],
              ),
              Text('SPESIFIKASI', style: _StitchTextStyles.smallMuted),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Tipe Kendaraan',
                  value: event.vehicleType == 'MATIC' ? 'Matic' : 'Kopling',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Metric(
                  label: 'Maks. Piston',
                  value: '${_decimal(event.maxPistonDiameterMm)} mm',
                  accent: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Metric(
                  label: 'Braket Waktu',
                  value: '${_decimal(event.bracketSeconds)} Detik',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.accent = false,
  });

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [_StitchShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _StitchTextStyles.smallMuted),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: accent
                ? _StitchTextStyles.technicalPrimary
                : _StitchTextStyles.technical,
          ),
        ],
      ),
    );
  }
}

class _ScrutineeringCard extends StatelessWidget {
  const _ScrutineeringCard();

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.fact_check, size: 20, color: _StitchColors.secondary),
              SizedBox(width: 4),
              Text(
                'Scrutineering & Ketentuan IMI',
                style: _StitchTextStyles.sectionTitle,
              ),
            ],
          ),
          const SizedBox(height: 8),
          const _RequirementRow(
            icon: Icons.schedule,
            iconColor: _StitchColors.primaryContainer,
            title: 'Jadwal Scrutineering',
            description: 'Pukul 14:30 – 17:00 WIB di Area Paddock Utama. Keterlambatan dikenakan sanksi administrasi.',
          ),
          const SizedBox(height: 8),
          const _RequirementRow(
            icon: Icons.shield,
            iconColor: _StitchColors.tertiary,
            title: 'Ketentuan Resmi IMI',
            description: 'Pembalap wajib memiliki KIS aktif, mengenakan helm full-face SNI/DOT, wearpack balap, dan sepatu pelindung.',
          ),
        ],
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _StitchTextStyles.labelMedium),
              const SizedBox(height: 2),
              Text(description, style: _StitchTextStyles.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [_StitchShadows.small],
      ),
      child: child,
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _StitchColors.primaryContainer),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: _StitchTextStyles.bodyMediumOnSurface),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = status == 'PUBLISHED'
        ? _StitchColors.secondaryFixed
        : status == 'ONGOING'
        ? _StitchColors.tertiaryFixed
        : _StitchColors.surfaceContainerHigh;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(_statusLabel(status), style: _StitchTextStyles.status),
    );
  }
}

String _statusLabel(String status) => switch (status) {
  'PUBLISHED' => 'DIPUBLIKASIKAN',
  'ONGOING' => 'BERLANGSUNG',
  'COMPLETED' => 'SELESAI',
  'REJECTED' => 'DITOLAK',
  _ => status,
};

String _date(DateTime date) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${_weekday(date.weekday)}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

String _weekday(int weekday) => switch (weekday) {
  DateTime.monday => 'Senin',
  DateTime.tuesday => 'Selasa',
  DateTime.wednesday => 'Rabu',
  DateTime.thursday => 'Kamis',
  DateTime.friday => 'Jumat',
  DateTime.saturday => 'Sabtu',
  _ => 'Minggu',
};

String _currency(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

class _StitchColors {
  const _StitchColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const secondary = Color(0xFF006398);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const tertiary = Color(0xFF006847);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _StitchTextStyles {
  const _StitchTextStyles._();

  static const topTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const eventTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const bodyMediumOnSurface = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _StitchColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _StitchColors.onSurfaceVariant,
  );
  static const bodySmallOnSurface = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _StitchColors.onSurface,
  );
  static const labelMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
  static const official = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const price = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 24,
    height: 32 / 24,
    letterSpacing: -0.48,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primaryContainer,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const technicalPrimary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primaryContainer,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
  );
}

class _StitchShadows {
  const _StitchShadows._();

  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const topBar = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 8,
    offset: Offset(0, 1),
  );
  static const sticky = BoxShadow(
    color: Color(0x0F111C2D),
    blurRadius: 16,
    offset: Offset(0, -4),
  );
}
