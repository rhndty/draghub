import 'package:flutter/material.dart';

import '../../models/event_model.dart';
import '../../models/event_registration_model.dart';
import '../../models/motorcycle_model.dart';
import '../../services/motorcycle_service.dart';
import '../../services/registration_service.dart';
import '../../theme/app_theme.dart';
import 'payment_upload_screen.dart';

class RegisterEventScreen extends StatefulWidget {
  const RegisterEventScreen({super.key, required this.event});

  final EventModel event;

  @override
  State<RegisterEventScreen> createState() => _RegisterEventScreenState();
}

class _RegisterEventScreenState extends State<RegisterEventScreen> {
  final _motorcycleService = MotorcycleService();
  final _registrationService = RegistrationService();
  MotorcycleModel? _selectedBike;

  late Future<List<MotorcycleModel>> _bikesFuture;

  @override
  void initState() {
    super.initState();
    _bikesFuture = _loadBikes();
  }

  Future<List<MotorcycleModel>> _loadBikes() async {
    final bikes = await _motorcycleService.getMyMotorcycles();
    bikes.sort((a, b) {
      final aEligible = _isEligible(a) ? 0 : 1;
      final bEligible = _isEligible(b) ? 0 : 1;
      return aEligible.compareTo(bEligible);
    });
    return bikes;
  }

  bool _isEligible(MotorcycleModel bike) {
    return bike.vehicleType.value == widget.event.vehicleType &&
        bike.pistonDiameterMm <= widget.event.maxPistonDiameterMm;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _StitchColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _RegisterTopBar(onBack: () => Navigator.of(context).maybePop()),
            Expanded(
              child: FutureBuilder<List<MotorcycleModel>>(
                future: _bikesFuture,
                builder: (context, bikeSnapshot) {
                  final bikes = bikeSnapshot.data ?? const <MotorcycleModel>[];
                  final selectedStillEligible = bikes.any(
                    (bike) =>
                        bike.bikeId == _selectedBike?.bikeId && _isEligible(bike),
                  );
                  final selectedBike = selectedStillEligible
                      ? _selectedBike
                      : null;

                  return StreamBuilder<EventRegistrationModel?>(
                    stream: _registrationService
                        .getMyRegistrationForEventStream(widget.event.eventId),
                    builder: (context, registrationSnapshot) {
                      final hasRegistration = registrationSnapshot.data != null;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          _EventSummary(event: widget.event),
                          const SizedBox(height: 16),
                          _SelectionHeading(event: widget.event),
                          const SizedBox(height: 8),
                          if (bikeSnapshot.connectionState ==
                              ConnectionState.waiting)
                            const Padding(
                              padding: EdgeInsets.all(32),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (bikeSnapshot.hasError)
                            _LoadError(
                              onRetry: () => setState(() {
                                _bikesFuture = _loadBikes();
                              }),
                            )
                          else if (bikes.isEmpty)
                            const _NoEligibleBikes()
                          else
                            ...bikes.map((bike) {
                              final eligible = _isEligible(bike);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: _MotorcycleCard(
                                  bike: bike,
                                  event: widget.event,
                                  selected: selectedBike?.bikeId == bike.bikeId,
                                  onTap: () {
                                    if (!eligible) {
                                      final overSpec =
                                          bike.pistonDiameterMm >
                                          widget.event.maxPistonDiameterMm;
                                      final msg = overSpec
                                          ? 'Motor Over Spec (${_decimal(bike.pistonDiameterMm)} mm > batas ${_decimal(widget.event.maxPistonDiameterMm)} mm).'
                                          : 'Tipe transmisi motor tidak sesuai kelas ${_vehicleLabel(widget.event.vehicleType)}.';
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(msg)),
                                      );
                                      return;
                                    }
                                    setState(() => _selectedBike = bike);
                                  },
                                ),
                              );
                            }),
                          const SizedBox(height: 8),
                          const _PolicyCallout(),
                          if (hasRegistration) ...[
                            const SizedBox(height: 12),
                            const _AlreadyRegisteredNotice(),
                          ],
                          const SizedBox(height: 16),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: FutureBuilder<List<MotorcycleModel>>(
        future: _bikesFuture,
        builder: (context, bikeSnapshot) {
          return StreamBuilder<EventRegistrationModel?>(
            stream: _registrationService.getMyRegistrationForEventStream(
              widget.event.eventId,
            ),
            builder: (context, registrationSnapshot) {
              final hasRegistration = registrationSnapshot.data != null;
              final canContinue =
                  _selectedBike != null &&
                  bikeSnapshot.hasData &&
                  !hasRegistration &&
                  widget.event.isRegistrationOpen;
              return _PaymentBottomBar(
                fee: widget.event.registrationFee,
                enabled: canContinue,
                onPressed: canContinue
                    ? () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PaymentUploadScreen(
                            event: widget.event,
                            motorcycle: _selectedBike!,
                          ),
                        ),
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}

class _RegisterTopBar extends StatelessWidget {
  const _RegisterTopBar({required this.onBack});

  final VoidCallback onBack;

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
            onPressed: onBack,
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back, size: 24),
          ),
          const SizedBox(width: 4),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DRAGHUB RIDER', style: _StitchTextStyles.brand),
                Text('Detail Event', style: _StitchTextStyles.topTitle),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _StitchColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, size: 18, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _EventSummary extends StatelessWidget {
  const _EventSummary({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(16)),
        boxShadow: [_StitchShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _StitchColors.primaryFixed,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.verified,
                      size: 13,
                      color: _StitchColors.primary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'EVENT RESMI DRAGHUB',
                      style: _StitchTextStyles.officialBadge,
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.sports_motorsports,
                    size: 14,
                    color: _StitchColors.onSurfaceVariant,
                  ),
                  SizedBox(width: 4),
                  Text('201 Meter', style: _StitchTextStyles.smallMutedBold),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(event.title, style: _StitchTextStyles.eventTitle),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.tune, size: 16, color: _StitchColors.primary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Kelas: ${_classDescription(event)}',
                  style: _StitchTextStyles.classSummary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  title: 'Biaya Registrasi',
                  value: _formatCurrency(event.registrationFee),
                  price: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryTile(
                  title: 'Jadwal Lintasan',
                  value: _formatDate(event.eventDate),
                  detail: 'Paddock 14:00 WIB',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.title,
    required this.value,
    this.detail,
    this.price = false,
  });

  final String title;
  final String value;
  final String? detail;
  final bool price;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _StitchTextStyles.smallMuted),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: price
                ? _StitchTextStyles.summaryPrice
                : _StitchTextStyles.labelMedium,
          ),
          if (detail != null) Text(detail!, style: _StitchTextStyles.bodySmall),
        ],
      ),
    );
  }
}

class _SelectionHeading extends StatelessWidget {
  const _SelectionHeading({required this.event});

  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PILIH MOTOR DARI GARASI',
                style: _StitchTextStyles.sectionOverline,
              ),
              Text(
                'Sesuai regulasi teknis kelas ${_vehicleLabel(event.vehicleType)} ${_decimal(event.maxPistonDiameterMm)}mm',
                style: _StitchTextStyles.bodySmall,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: _StitchColors.tertiaryFixed,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.check_circle,
                size: 12,
                color: _StitchColors.onTertiaryFixed,
              ),
              SizedBox(width: 4),
              Text('Legal', style: _StitchTextStyles.legalBadge),
            ],
          ),
        ),
      ],
    );
  }
}

class _MotorcycleCard extends StatelessWidget {
  const _MotorcycleCard({
    required this.bike,
    required this.event,
    required this.selected,
    required this.onTap,
  });

  final MotorcycleModel bike;
  final EventModel event;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bikeName = '${bike.brand} ${bike.modelName}';
    final sameType = bike.vehicleType.value == event.vehicleType;
    final overSpec = bike.pistonDiameterMm > event.maxPistonDiameterMm;
    final legal = sameType && !overSpec;

    return Opacity(
      opacity: legal ? 1 : 0.72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _StitchColors.surfaceContainerLowest,
              gradient: selected
                  ? const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Color(0x33FFDADA), Colors.white],
                    )
                  : null,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                selected ? _StitchShadows.selected : _StitchShadows.small,
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MotorcycleImage(bike: bike),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  bikeName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _StitchTextStyles.motorcycleTitle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (legal) _RadioIndicator(selected: selected),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tipe: ${_vehicleLabel(bike.vehicleType.value)} • Piston ${_decimal(bike.pistonDiameterMm)} mm',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _StitchTextStyles.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Piston: ${_decimal(bike.pistonDiameterMm)} mm',
                                style: selected
                                    ? _StitchTextStyles.technicalPrimary
                                    : _StitchTextStyles.technical,
                              ),
                              _LegalPill(
                                legal: legal,
                                overSpec: overSpec,
                                sameType: sameType,
                                maxPistonMm: event.maxPistonDiameterMm,
                                actualPistonMm: bike.pistonDiameterMm,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _StitchColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _BikeDetail(
                          label: 'Tipe Kendaraan',
                          value: _vehicleLabel(bike.vehicleType.value),
                        ),
                      ),
                      Expanded(
                        child: _BikeDetail(
                          label: 'Nomor Rangka/Mesin',
                          value: bike.bikeId,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MotorcycleImage extends StatelessWidget {
  const _MotorcycleImage({required this.bike});

  final MotorcycleModel bike;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_StitchShadows.small],
      ),
      child: Stack(
        children: [
          const Center(
            child: Icon(
              Icons.two_wheeler,
              size: 38,
              color: _StitchColors.onSurfaceVariant,
            ),
          ),
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xD9263143),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '#${bike.bikeId.length > 5 ? bike.bikeId.substring(0, 5) : bike.bikeId}',
                style: _StitchTextStyles.bikeNumber,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadioIndicator extends StatelessWidget {
  const _RadioIndicator({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: selected
            ? _StitchColors.primary
            : _StitchColors.surfaceContainerHigh,
        shape: BoxShape.circle,
        boxShadow: selected ? const [_StitchShadows.small] : null,
      ),
      child: selected
          ? const Icon(Icons.check, size: 16, color: _StitchColors.onPrimary)
          : null,
    );
  }
}

class _LegalPill extends StatelessWidget {
  const _LegalPill({
    required this.legal,
    required this.overSpec,
    required this.sameType,
    required this.maxPistonMm,
    required this.actualPistonMm,
  });

  final bool legal;
  final bool overSpec;
  final bool sameType;
  final double maxPistonMm;
  final double actualPistonMm;

  @override
  Widget build(BuildContext context) {
    final background = legal
        ? _StitchColors.tertiaryFixed
        : const Color(0xFFFFDAD6);
    final foreground = legal
        ? _StitchColors.onTertiaryFixed
        : const Color(0xFF93000A);
    final label = legal
        ? '≤${_decimal(maxPistonMm)}mm Legal'
        : overSpec
        ? 'Over Spec (+${_decimal(actualPistonMm - maxPistonMm)}mm)'
        : 'Transmisi Tidak Sesuai';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            legal ? Icons.check : Icons.warning_amber_rounded,
            size: 10,
            color: foreground,
          ),
          const SizedBox(width: 2),
          Text(
            label,
            style: _StitchTextStyles.legalBadge.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class _BikeDetail extends StatelessWidget {
  const _BikeDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _StitchTextStyles.smallMuted),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _StitchTextStyles.technical,
        ),
      ],
    );
  }
}

class _NoEligibleBikes extends StatelessWidget {
  const _NoEligibleBikes();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [_StitchShadows.small],
      ),
      child: const Column(
        children: [
          Icon(Icons.no_crash, size: 36, color: _StitchColors.onSurfaceVariant),
          SizedBox(height: 8),
          Text(
            'Belum ada motor yang memenuhi regulasi kelas ini.',
            textAlign: TextAlign.center,
            style: _StitchTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _AlreadyRegisteredNotice extends StatelessWidget {
  const _AlreadyRegisteredNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline, color: _StitchColors.onSurfaceVariant),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Akun ini sudah terdaftar pada event tersebut.',
              style: _StitchTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Motor dari garasi gagal dimuat.',
            style: _StitchTextStyles.bodySmall,
          ),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _PolicyCallout extends StatelessWidget {
  const _PolicyCallout();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _StitchColors.primaryFixed.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [_StitchShadows.small],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(top: 2),
            decoration: const BoxDecoration(
              color: _StitchColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.gavel,
              size: 18,
              color: _StitchColors.onPrimary,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Perhatian Regulasi Resmi',
                  style: _StitchTextStyles.policyTitle,
                ),
                SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Satu rider hanya dapat mendaftar 1 kali per event balap. Biaya registrasi ',
                      ),
                      TextSpan(
                        text: 'tidak dapat dikembalikan',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _StitchColors.onSurface,
                        ),
                      ),
                      TextSpan(
                        text: ' jika kendaraan didiskualifikasi saat scrutineering resmi di paddock atau gagal hadir.',
                      ),
                    ],
                  ),
                  style: _StitchTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentBottomBar extends StatelessWidget {
  const _PaymentBottomBar({
    required this.fee,
    required this.enabled,
    required this.onPressed,
  });

  final int fee;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xF2FFFFFF),
          boxShadow: [_StitchShadows.sticky],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Pembayaran',
                    style: _StitchTextStyles.smallMuted,
                  ),
                  Text(_formatCurrency(fee), style: _StitchTextStyles.total),
                ],
              ),
            ),
            SizedBox(
              width: 220,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: enabled ? onPressed : null,
                icon: const Text('Lanjut Bayar'),
                label: const Icon(Icons.arrow_forward, size: 18),
                iconAlignment: IconAlignment.start,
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
          ],
        ),
      ),
    );
  }
}

String _classDescription(EventModel event) =>
    '${_vehicleLabel(event.vehicleType)} s.d ${_decimal(event.maxPistonDiameterMm)} mm - Braket ${_decimal(event.bracketSeconds)}';

String _vehicleLabel(String value) =>
    value.toUpperCase() == 'MATIC' ? 'Matic' : 'Kopling';

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

String _formatCurrency(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

String _formatDate(DateTime date) {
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

class _StitchColors {
  const _StitchColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const onTertiaryFixed = Color(0xFF002113);
}

class _StitchTextStyles {
  const _StitchTextStyles._();

  static const brand = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const topTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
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
  static const officialBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
  static const smallMutedBold = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
  static const classSummary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const summaryPrice = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const labelMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _StitchColors.onSurfaceVariant,
  );
  static const sectionOverline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const legalBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onTertiaryFixed,
  );
  static const motorcycleTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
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
    color: _StitchColors.primary,
  );
  static const bikeNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const policyTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const total = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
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
  static const selected = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 8,
    offset: Offset(0, 4),
  );
  static const sticky = BoxShadow(
    color: Color(0x0F000000),
    blurRadius: 16,
    offset: Offset(0, -4),
  );
}
