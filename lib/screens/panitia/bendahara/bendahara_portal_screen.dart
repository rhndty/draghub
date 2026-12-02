import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../models/event_registration_model.dart';
import '../../../models/user_model.dart';
import '../../../services/event_service.dart';
import '../../../services/kas_service.dart';
import '../../../services/registration_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/drag_hub_bottom_nav.dart';
import '../../../widgets/drag_hub_role_header.dart';
import 'cash_flow_view.dart';
import 'payment_verification_view.dart';
import 'payment_config_screen.dart';

class BendaharaPortalScreen extends StatefulWidget {
  const BendaharaPortalScreen({super.key});

  @override
  State<BendaharaPortalScreen> createState() => _BendaharaPortalScreenState();
}

class _BendaharaPortalScreenState extends State<BendaharaPortalScreen> {
  int _index = 0;
  final _kasService = KasService();
  final _eventService = EventService();

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Dashboard(
        kasService: _kasService,
        eventService: _eventService,
        onOpenQueue: () => setState(() => _index = 1),
      ),
      const TabPembayaranView(),
      const TabKasView(),
      _ReportView(kasService: _kasService),
      const PaymentConfigScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      body: Column(
        children: [
          DragHubRoleHeader(
            title: _headerTitle,
            subtitle: _headerSubtitle,
            roleLabel: 'BENDAHARA',
            icon: Icons.account_balance_wallet_outlined,
            onBack: _index == 0 ? null : () => setState(() => _index = 0),
            onLogout: () => FirebaseAuth.instance.signOut(),
          ),
          Expanded(child: pages[_index]),
        ],
      ),
      bottomNavigationBar: DragHubBottomNav(
        role: UserRole.treasurer,
        currentIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
      ),
    );
  }

  String get _headerTitle => switch (_index) {
    0 => 'Dashboard Bendahara',
    1 => 'Verifikasi Pembayaran',
    2 => 'Arus Kas',
    3 => 'Laporan Keuangan',
    _ => 'Pengaturan Pembayaran',
  };

  String get _headerSubtitle => switch (_index) {
    0 => 'DRAGHUB FINANCE CONTROL',
    1 => 'VERIFIKASI TRANSFER & TERBITKAN NOMOR START',
    2 => 'BUKU KAS KOMUNITAS READ-ONLY',
    3 => 'LAPORAN KEUANGAN KOMUNITAS',
    _ => 'KONFIGURASI VIRTUAL ACCOUNT & QRIS',
  };
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({
    required this.kasService,
    required this.eventService,
    required this.onOpenQueue,
  });

  final KasService kasService;
  final EventService eventService;
  final VoidCallback onOpenQueue;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
      children: [
        const _FinanceSyncStrip(),
        const SizedBox(height: 14),
        StreamBuilder<Map<String, dynamic>>(
          stream: kasService.getFinancialSummaryStream(),
          builder: (context, snapshot) {
            final data = snapshot.data ?? const <String, dynamic>{};
            return _StitchBalanceCard(
              amount: (data['totalSaldo'] as num?)?.toInt() ?? 0,
            );
          },
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<EventModel>>(
          stream: eventService.getEventsStream(status: 'PUBLISHED'),
          builder: (context, snapshot) {
            final activeEvents = snapshot.data ?? const <EventModel>[];
            if (activeEvents.isEmpty) return const _StitchNoEventCard();
            return _StitchQuotaCard(event: activeEvents.first);
          },
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: RegistrationService().getMyRegistrationsStream().map(
            (registrations) => registrations
                .where(
                  (registration) =>
                      registration.paymentStatus == PaymentStatus.pending,
                )
                .map(
                  (registration) => <String, dynamic>{
                    'registrationId': registration.registrationId,
                  },
                )
                .toList(),
          ),
          builder: (context, registrationSnapshot) =>
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: kasService.getRegistrationsByPaymentStatusStream(
                  'PENDING',
                ),
                builder: (context, pendingSnapshot) {
                  final pendingCount = pendingSnapshot.data?.length ?? 0;
                  return _StitchPendingBanner(
                    count: pendingCount,
                    onTap: onOpenQueue,
                  );
                },
              ),
        ),
        const SizedBox(height: 12),
        const _StitchRulesBanner(),
        const SizedBox(height: 12),
        _StitchDashboardAction(onOpenQueue: onOpenQueue),
      ],
    );
  }
}

class _FinanceSyncStrip extends StatelessWidget {
  const _FinanceSyncStrip();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
    decoration: BoxDecoration(
      color: _FinanceColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [_FinanceShadows.small],
    ),
    child: const Row(
      children: [
        Icon(Icons.circle, size: 9, color: _FinanceColors.tertiary),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SINKRONISASI REALTIME', style: _FinanceText.overlineGreen),
              Text('BCA Virtual & Mutasi Terhubung', style: _FinanceText.label),
            ],
          ),
        ),
        Icon(Icons.verified_user, size: 16, color: _FinanceColors.tertiary),
        SizedBox(width: 4),
        Text('IMI SYNC', style: _FinanceText.smallBold),
      ],
    ),
  );
}

class _StitchBalanceCard extends StatelessWidget {
  const _StitchBalanceCard({required this.amount});
  final int amount;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _FinanceColors.surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [_FinanceShadows.card],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Text(
                    'SALDO KAS EVENT & KOMUNITAS',
                    style: _FinanceText.smallMuted,
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.check_circle,
                    size: 16,
                    color: _FinanceColors.tertiary,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(_rupiah(amount), style: _FinanceText.balance),
              const SizedBox(height: 3),
              const Text(
                'Saldo bersih dari mutasi kas terverifikasi',
                style: _FinanceText.bodySmall,
              ),
            ],
          ),
        ),
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _FinanceColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.sync, color: _FinanceColors.onSurfaceVariant),
        ),
      ],
    ),
  );
}

class _StitchQuotaCard extends StatelessWidget {
  const _StitchQuotaCard({required this.event});
  final EventModel event;
  @override
  Widget build(BuildContext context) {
    final progress = event.quota <= 0
        ? 0.0
        : (event.registeredCount / event.quota).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _FinanceColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.sports_motorsports,
                color: _FinanceColors.primary,
                size: 19,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  event.title,
                  style: _FinanceText.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _EventStatusChip(status: event.status),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Terisi ${event.registeredCount} Pembalap (${_rupiah(event.registeredCount * event.registrationFee)})',
                style: _FinanceText.smallMuted,
              ),
              Text(
                'Sisa ${event.remainingQuota}/${event.quota}',
                style: _FinanceText.queueStatus.copyWith(
                  color: _FinanceColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              color: _FinanceColors.primaryContainer,
              backgroundColor: _FinanceColors.surfaceContainerHigh,
            ),
          ),
        ],
      ),
    );
  }
}

class _EventStatusChip extends StatelessWidget {
  const _EventStatusChip({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: _FinanceColors.primaryFixed,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      status,
      style: _FinanceText.queueStatus.copyWith(color: _FinanceColors.primary),
    ),
  );
}

class _StitchNoEventCard extends StatelessWidget {
  const _StitchNoEventCard();
  @override
  Widget build(BuildContext context) =>
      const _FinancePanel(text: 'Belum ada event PUBLISHED yang aktif.');
}

class _FinancePanel extends StatelessWidget {
  const _FinancePanel({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _FinanceColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: _FinanceText.bodySmall),
  );
}

class _StitchPendingBanner extends StatelessWidget {
  const _StitchPendingBanner({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: _FinanceColors.primaryFixed,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _FinanceColors.surface,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.pending_actions,
                color: _FinanceColors.primary,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count Bukti Transfer Menunggu',
                    style: _FinanceText.sectionTitle,
                  ),
                  const Text(
                    'Buka antrean untuk memeriksa pembayaran masuk.',
                    style: _FinanceText.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _FinanceColors.primary),
          ],
        ),
      ),
    ),
  );
}

class _StitchRulesBanner extends StatelessWidget {
  const _StitchRulesBanner();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: _FinanceColors.secondaryFixed,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, color: _FinanceColors.secondary),
        SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Verifikasi pembayaran hanya aktif saat event ',
              children: [
                TextSpan(
                  text: 'PUBLISHED',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: '. Saat ONGOING/COMPLETED, loket digital terkunci.',
                ),
              ],
            ),
            style: _FinanceText.bodySmall,
          ),
        ),
      ],
    ),
  );
}

class _StitchDashboardAction extends StatelessWidget {
  const _StitchDashboardAction({required this.onOpenQueue});
  final VoidCallback onOpenQueue;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: onOpenQueue,
      icon: const Icon(Icons.verified_outlined),
      label: const Text('Buka Antrean Verifikasi Pembayaran'),
    ),
  );
}

class _ReportView extends StatelessWidget {
  const _ReportView({required this.kasService});
  final KasService kasService;
  @override
  Widget build(BuildContext context) => StreamBuilder<Map<String, dynamic>>(
    stream: kasService.getFinancialSummaryStream(),
    builder: (context, snapshot) {
      final data = snapshot.data ?? const <String, dynamic>{};
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Row(
            children: [
              Icon(Icons.assignment_turned_in, color: _FinanceColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ekspor Pertanggungjawaban (LPJ) Keuangan',
                  style: _FinanceText.reportTitle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Standar laporan Federasi Olahraga Sepeda Motor Indonesia',
            style: _FinanceText.bodySmall,
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                _row(
                  'Saldo akhir',
                  _rupiah((data['totalSaldo'] as num?)?.toInt() ?? 0),
                  _FinanceColors.onSurface,
                ),
                _row(
                  'Pemasukan',
                  _rupiah((data['totalMasuk'] as num?)?.toInt() ?? 0),
                  _FinanceColors.tertiary,
                ),
                _row(
                  'Pengeluaran',
                  _rupiah((data['totalKeluar'] as num?)?.toInt() ?? 0),
                  _FinanceColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Unduh Laporan PDF Resmi (TTD Digital)'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.table_view),
              label: const Text('Ekspor Data Buku Kas (.CSV / Excel)'),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Hendra Wijaya (Bendahara) • IMI-JAWATIMUR-2025',
            textAlign: TextAlign.center,
            style: _FinanceText.smallMuted,
          ),
        ],
      );
    },
  );
}

Widget _row(String title, String value, Color color) => ListTile(
  title: Text(title),
  trailing: Text(
    value,
    style: TextStyle(fontWeight: FontWeight.w700, color: color),
  ),
);

String _rupiah(int value) {
  final digits = value.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return '${value < 0 ? '-' : ''}Rp $digits';
}

class _FinanceColors {
  const _FinanceColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _FinanceText {
  const _FinanceText._();
  static const overlineGreen = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.tertiary,
  );
  static const label = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurface,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurface,
  );
  static const smallBold = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const queueStatus = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
  );
  static const balance = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 36,
    height: 44 / 36,
    letterSpacing: -1.08,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.primary,
  );
  static const reportTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurface,
  );
}

class _FinanceShadows {
  const _FinanceShadows._();
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 5,
    offset: Offset(0, 2),
  );
}
