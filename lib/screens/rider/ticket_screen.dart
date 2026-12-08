import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/event_model.dart';
import '../../models/event_registration_model.dart';
import '../../services/event_service.dart';
import '../../services/registration_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pit_pass_qr_card.dart';
import 'payment_upload_screen.dart';
import 'scrut_result_screen.dart';

class TicketScreen extends StatefulWidget {
  const TicketScreen({super.key});

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  final _registrationService = RegistrationService();
  final _eventService = EventService();
  int _tab = 0;

  bool _isActive(EventRegistrationModel registration, EventModel? event) {
    if (event?.status == 'COMPLETED') return false;
    return registration.paymentStatus != PaymentStatus.rejected &&
        registration.attendanceStatus != AttendanceStatus.absent;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _TicketColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _TicketHeader(),
            Expanded(
              child: StreamBuilder<List<EventModel>>(
                stream: _eventService.getEventsStream(),
                builder: (context, eventSnapshot) {
                  final eventsById = <String, EventModel>{
                    for (final event in eventSnapshot.data ?? const <EventModel>[])
                      event.eventId: event,
                  };
                  return StreamBuilder<List<EventRegistrationModel>>(
                    stream: _registrationService.getMyRegistrationsStream(),
                    builder: (context, snapshot) {
                      final registrations =
                          snapshot.data ?? const <EventRegistrationModel>[];
                      final activeCount = registrations
                          .where(
                            (registration) => _isActive(
                              registration,
                              eventsById[registration.eventId],
                            ),
                          )
                          .length;
                      final historyCount = registrations.length - activeCount;
                      final filtered = registrations.where((registration) {
                        final active = _isActive(
                          registration,
                          eventsById[registration.eventId],
                        );
                        return _tab == 0 ? active : !active;
                      }).toList();

                      return Column(
                        children: [
                          _TicketTabs(
                            selected: _tab,
                            activeCount: activeCount,
                            historyCount: historyCount,
                            onChanged: (value) => setState(() => _tab = value),
                          ),
                          Expanded(
                            child: filtered.isEmpty
                                ? _EmptyTickets(isHistory: _tab == 1)
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      16,
                                      24,
                                    ),
                                    itemCount: filtered.length,
                                    itemBuilder: (context, index) {
                                      final registration = filtered[index];
                                      return _TicketMemberName(
                                        registration: registration,
                                        event: eventsById[registration.eventId],
                                      );
                                    },
                                  ),
                          ),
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
    );
  }
}

class _TicketMemberName extends StatelessWidget {
  const _TicketMemberName({required this.registration, this.event});
  final EventRegistrationModel registration;
  final EventModel? event;

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    future: FirebaseFirestore.instance
        .collection('users')
        .doc(registration.userId)
        .get(),
    builder: (context, snapshot) {
      final profileName = snapshot.data?.data()?['fullName']?.toString().trim();
      final storedName = registration.riderName.trim();
      final name = profileName != null && profileName.isNotEmpty
          ? profileName
          : storedName.isNotEmpty && storedName.toLowerCase() != 'pembalap'
          ? storedName
          : 'Anggota';
      return _RegistrationTicket(
        registration: registration,
        event: event,
        memberName: name,
      );
    },
  );
}

class _TicketHeader extends StatelessWidget {
  const _TicketHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xF2FFFFFF),
        boxShadow: [_TicketShadows.header],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _TicketColors.primaryContainer,
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            child: const Icon(
              Icons.sports_score,
              size: 20,
              color: _TicketColors.onPrimary,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DRAGHUB RIDER', style: _TicketText.brand),
                Text('Tiket Saya', style: _TicketText.headerTitle),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            tooltip: 'Pemberitahuan',
            icon: const Icon(
              Icons.notifications,
              color: _TicketColors.onSurfaceVariant,
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _TicketColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              size: 18,
              color: _TicketColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketTabs extends StatelessWidget {
  const _TicketTabs({
    required this.selected,
    required this.activeCount,
    required this.historyCount,
    required this.onChanged,
  });

  final int selected;
  final int activeCount;
  final int historyCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: _TicketColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [_TicketShadows.small],
        ),
        child: Row(
          children: [
            Expanded(
              child: _TabButton(
                selected: selected == 0,
                icon: Icons.confirmation_number,
                label: 'Tiket Aktif ($activeCount)',
                onPressed: () => onChanged(0),
              ),
            ),
            Expanded(
              child: _TabButton(
                selected: selected == 1,
                icon: Icons.history,
                label: 'Riwayat Balap ($historyCount)',
                onPressed: () => onChanged(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: TextButton.styleFrom(
        foregroundColor: selected
            ? _TicketColors.onPrimary
            : _TicketColors.onSurfaceVariant,
        backgroundColor: selected
            ? _TicketColors.primaryContainer
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: _TicketText.tab,
      ),
    );
  }
}

class _RegistrationTicket extends StatelessWidget {
  const _RegistrationTicket({
    required this.registration,
    this.event,
    this.memberName,
  });

  final EventRegistrationModel registration;
  final EventModel? event;
  final String? memberName;

  @override
  Widget build(BuildContext context) {
    if (event != null) {
      return _buildTicket(event!);
    }
    return FutureBuilder<EventModel?>(
      future: EventService().getEventById(registration.eventId),
      builder: (context, snapshot) {
        final loaded = snapshot.data;
        if (loaded == null) {
          return const SizedBox.shrink();
        }
        return _buildTicket(loaded);
      },
    );
  }

  Widget _buildTicket(EventModel resolvedEvent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          if (registration.paymentStatus == PaymentStatus.pending)
            _PendingTicket(
              registration: registration,
              event: resolvedEvent,
              memberName: memberName,
            ),
          if (registration.paymentStatus == PaymentStatus.rejected)
            _RejectedTicket(
              registration: registration,
              event: resolvedEvent,
              memberName: memberName,
            ),
          if (registration.paymentStatus == PaymentStatus.paid)
            _PaidTicket(
              registration: registration,
              event: resolvedEvent,
              memberName: memberName,
            ),
        ],
      ),
    );
  }
}

class _PaidTicket extends StatelessWidget {
  const _PaidTicket({
    required this.registration,
    required this.event,
    this.memberName,
  });

  final EventRegistrationModel registration;
  final EventModel event;
  final String? memberName;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PitPassQrCard(
          registration: registration,
          memberName: memberName,
          eventTitle: event.title,
          eventLocation: event.location,
          eventDate: event.eventDate,
          bracketSeconds: event.bracketSeconds,
          isEventCompleted: event.status == 'COMPLETED',
          qrBuilder: (context, data) => _QrNetwork(data: data),
        ),
        if (registration.scrutineeringStatus !=
            ScrutineeringStatus.pending) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ScrutResultScreen(
                    event: event,
                    registration: registration,
                  ),
                ),
              ),
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Lihat Hasil Scrutineering & Podium'),
            ),
          ),
        ],
      ],
    );
  }
}

class _PendingTicket extends StatelessWidget {
  const _PendingTicket({
    required this.registration,
    required this.event,
    this.memberName,
  });

  final EventRegistrationModel registration;
  final EventModel event;
  final String? memberName;

  @override
  Widget build(BuildContext context) {
    return _StatusTicketCard(
      color: _TicketColors.pendingLight,
      badge: 'PENDING',
      badgeColor: _TicketColors.pendingBadge,
      badgeTextColor: _TicketColors.pendingText,
      title: 'Menunggu Verifikasi Bendahara',
      icon: Icons.schedule,
      message:
          'Bukti transfer sudah diterima dan sedang diperiksa oleh Bendahara.',
      proofUrl: registration.paymentProofUrl,
    );
  }
}

class _RejectedTicket extends StatelessWidget {
  const _RejectedTicket({
    required this.registration,
    required this.event,
    this.memberName,
  });

  final EventRegistrationModel registration;
  final EventModel event;
  final String? memberName;

  @override
  Widget build(BuildContext context) {
    return _StatusTicketCard(
      color: _TicketColors.rejectedLight,
      badge: 'REJECTED',
      badgeColor: _TicketColors.rejectedBadge,
      badgeTextColor: _TicketColors.rejected,
      title: 'Pembayaran Ditolak',
      icon: Icons.cancel,
      message:
          registration.paymentRejectionReason ??
          'Alasan penolakan belum dicatat.',
      rejected: true,
      action: event.status == 'PUBLISHED'
          ? ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PaymentUploadScreen(
                    event: event,
                    registration: registration,
                  ),
                ),
              ),
              icon: const Icon(Icons.upload_file),
              label: const Text('Unggah Ulang Bukti Transfer'),
            )
          : null,
    );
  }
}

class _StatusTicketCard extends StatelessWidget {
  const _StatusTicketCard({
    required this.color,
    required this.badge,
    required this.badgeColor,
    required this.badgeTextColor,
    required this.title,
    required this.icon,
    required this.message,
    this.proofUrl,
    this.rejected = false,
    this.action,
  });

  final Color color;
  final String badge;
  final Color badgeColor;
  final Color badgeTextColor;
  final String title;
  final IconData icon;
  final String message;
  final String? proofUrl;
  final bool rejected;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_TicketShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 15, color: badgeTextColor),
                    const SizedBox(width: 4),
                    Text(
                      badge,
                      style: _TicketText.status.copyWith(color: badgeTextColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: _TicketText.cardTitle)),
            ],
          ),
          const SizedBox(height: 10),
          Text(message, style: _TicketText.bodyMedium),
          if (proofUrl != null && proofUrl!.isNotEmpty) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                proofUrl!,
                height: 130,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const _ProofFallback(),
              ),
            ),
          ],
          if (rejected && action != null) ...[
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: action!),
          ],
        ],
      ),
    );
  }
}

class _EmptyTickets extends StatelessWidget {
  const _EmptyTickets({this.isHistory = false});

  final bool isHistory;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isHistory ? Icons.history : Icons.confirmation_number,
              size: 48,
              color: _TicketColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              isHistory ? 'Belum ada riwayat balap' : 'Belum ada tiket aktif',
              style: _TicketText.cardTitle,
            ),
            const SizedBox(height: 4),
            Text(
              isHistory
                  ? 'Tiket dari event yang sudah selesai akan muncul di sini.'
                  : 'Tiket pendaftaranmu akan muncul di sini.',
              textAlign: TextAlign.center,
              style: _TicketText.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _QrNetwork extends StatelessWidget {
  const _QrNetwork({required this.data});

  final String data;

  @override
  Widget build(BuildContext context) => Image.network(
    'https://api.qrserver.com/v1/create-qr-code/?size=180x180&data=${Uri.encodeComponent(data)}',
    width: 176,
    height: 176,
    errorBuilder: (_, _, _) => const _QrFallback(),
  );
}

class _ProofFallback extends StatelessWidget {
  const _ProofFallback();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 130,
    child: Center(
      child: Icon(Icons.receipt_long, size: 48, color: _TicketColors.muted),
    ),
  );
}

class _QrFallback extends StatelessWidget {
  const _QrFallback();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 176,
    height: 176,
    child: Center(
      child: Icon(Icons.qr_code_2, size: 96, color: _TicketColors.primary),
    ),
  );
}

class _TicketColors {
  const _TicketColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const muted = Color(0xFF5C3F40);
  static const pendingLight = Color(0xFFFFF8E1);
  static const pendingBadge = Color(0xFFFFECB3);
  static const pendingText = Color(0xFF795548);
  static const rejectedLight = Color(0xFFFFF1F0);
  static const rejectedBadge = Color(0xFFFFDAD6);
  static const rejected = Color(0xFF93000A);
}

class _TicketText {
  const _TicketText._();

  static const brand = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _TicketColors.primary,
  );
  static const headerTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _TicketColors.onSurface,
  );
  static const tab = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
  );
  static const cardTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _TicketColors.onSurface,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _TicketColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _TicketColors.muted,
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
