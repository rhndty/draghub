import 'package:flutter/material.dart';

import '../../../services/kas_service.dart';
import '../../../theme/app_theme.dart';
import 'payment_detail_verification_screen.dart';

class TabPembayaranView extends StatefulWidget {
  const TabPembayaranView({super.key});

  @override
  State<TabPembayaranView> createState() => _TabPembayaranViewState();
}

class _TabPembayaranViewState extends State<TabPembayaranView> {
  final _kasService = KasService();
  String _status = 'PENDING';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _kasService.getRegistrationsByPaymentStatusStream(_status),
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <Map<String, dynamic>>[];
        return Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _VerificationHero(),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _PublishedOnlyNotice(),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _StatusTabs(
                selected: _status,
                onChanged: (value) => setState(() => _status = value),
                count: items.length,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _QueueSectionHeader(status: _status, count: items.length),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: snapshot.hasError
                  ? _PaymentErrorState(
                      message: snapshot.error.toString(),
                      onRetry: () => setState(() {}),
                    )
                  : snapshot.connectionState == ConnectionState.waiting &&
                        snapshot.data == null
                  ? const Center(child: CircularProgressIndicator())
                  : items.isEmpty
                  ? const _PaymentEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      itemCount: items.length,
                      itemBuilder: (context, index) => _PaymentQueueCard(
                        data: items[index],
                        status: _status,
                        priority: index == 0 && _status == 'PENDING',
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _VerificationHero extends StatelessWidget {
  const _VerificationHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _FinanceColors.surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [_FinanceShadows.card],
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _FinanceColors.primaryFixed,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.verified_outlined,
            color: _FinanceColors.primary,
            size: 23,
          ),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MEJA VERIFIKASI BENDAHARA', style: _FinanceText.overline),
              SizedBox(height: 3),
              Text('Antrean Pembayaran', style: _FinanceText.heroTitle),
              SizedBox(height: 2),
              Text(
                'Tinjau bukti transfer sebelum menerbitkan nomor start.',
                style: _FinanceText.bodySmall,
              ),
            ],
          ),
        ),
        const Icon(Icons.sync, color: _FinanceColors.tertiary, size: 18),
      ],
    ),
  );
}

class _PublishedOnlyNotice extends StatelessWidget {
  const _PublishedOnlyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _FinanceColors.secondaryFixed,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 19, color: _FinanceColors.secondary),
          SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: 'Verifikasi aktif hanya saat event ',
                children: [
                  TextSpan(
                    text: 'PUBLISHED',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _FinanceColors.primary,
                    ),
                  ),
                  TextSpan(
                    text: '. Event ONGOING/COMPLETED terkunci otomatis.',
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
}

class _QueueSectionHeader extends StatelessWidget {
  const _QueueSectionHeader({required this.status, required this.count});
  final String status;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Text(
          'Antrean Pembayaran Masuk',
          style: _FinanceText.sectionTitle,
        ),
      ),
      Text(
        '$count data • ${status == 'PENDING' ? 'Prioritas transfer' : 'Riwayat'}',
        style: _FinanceText.smallMuted,
      ),
    ],
  );
}

class _StatusTabs extends StatelessWidget {
  const _StatusTabs({
    required this.selected,
    required this.onChanged,
    required this.count,
  });

  final String selected;
  final ValueChanged<String> onChanged;
  final int count;

  @override
  Widget build(BuildContext context) {
    const tabs = <String, String>{
      'PENDING': 'Menunggu',
      'PAID': 'Lunas',
      'REJECTED': 'Ditolak',
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _FinanceColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: tabs.entries.map((entry) {
          final active = entry.key == selected;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(entry.key),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: active
                      ? _FinanceColors.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      entry.value,
                      style: _FinanceText.tab.copyWith(
                        color: active
                            ? _FinanceColors.onPrimary
                            : _FinanceColors.onSurfaceVariant,
                      ),
                    ),
                    if (active && entry.key == selected) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? Colors.white.withValues(alpha: .85)
                              : _FinanceColors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$count',
                          style: _FinanceText.tabCount.copyWith(
                            color: _FinanceColors.primary,
                          ),
                        ),
                      ),
                    ],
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

class _PaymentQueueCard extends StatefulWidget {
  const _PaymentQueueCard({
    required this.data,
    required this.status,
    required this.priority,
  });

  final Map<String, dynamic> data;
  final String status;
  final bool priority;

  @override
  State<_PaymentQueueCard> createState() => _PaymentQueueCardState();
}

class _PaymentQueueCardState extends State<_PaymentQueueCard> {
  bool _processing = false;

  bool get _canAct =>
      widget.status == 'PENDING' &&
      widget.data['eventStatus']?.toString().toUpperCase() == 'PUBLISHED';

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final status = widget.status;
    final priority = widget.priority;
    final registrationId = data['registrationId']?.toString() ?? '-';
    final memberName = data['memberName']?.toString().trim().isNotEmpty == true
        ? data['memberName'].toString()
        : data['riderName']?.toString().trim().isNotEmpty == true &&
              data['riderName'].toString().toLowerCase() != 'pembalap'
        ? data['riderName'].toString()
        : 'Anggota';
    final bike = data['bikeName']?.toString() ?? 'Motor';
    final amount = (data['registrationFee'] as num?)?.toInt() ?? 0;
    final eventTitle = data['eventTitle']?.toString() ?? 'Event';
    final eventStatus =
        data['eventStatus']?.toString().toUpperCase() ?? 'UNKNOWN';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: _FinanceColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(18)),
        boxShadow: [_FinanceShadows.card],
      ),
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '#${registrationId.length > 16 ? registrationId.substring(0, 16) : registrationId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _FinanceText.registration,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _PaymentMethodBadge(
                          method: data['paymentMethod']?.toString(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text('NAMA ANGGOTA', style: _FinanceText.memberLabel),
                    Text(memberName, style: _FinanceText.rider),
                    Text(bike, style: _FinanceText.bodySmall),
                    Text(eventTitle, style: _FinanceText.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _QueueStatus(status: status, priority: priority),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _FinanceColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _ProofThumbnail(url: data['paymentProofUrl']?.toString() ?? ''),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_rupiah(amount), style: _FinanceText.technical),
                          if (data['assignedStartNumber'] != null)
                            Text(
                              'No. Start #${data['assignedStartNumber']}',
                              style: _FinanceText.startNumber,
                            ),
                        ],
                      ),
                      Text(
                        'Motor: $bike',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _FinanceText.bodySmall,
                      ),
                      Text(
                        'Event: $eventTitle • $eventStatus',
                        style: _FinanceText.smallMuted,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PaymentDetailVerificationScreen(
                        data: data,
                        status: status,
                      ),
                    ),
                  ),
                  child: const Text('Lihat'),
                ),
              ],
            ),
          ),
          if (_canAct) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _processing ? null : () => _reject(context),
                    icon: const Icon(Icons.close),
                    label: const Text('Tolak'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _FinanceColors.error,
                      side: const BorderSide(color: _FinanceColors.error),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _processing ? null : () => _verify(context),
                    icon: _processing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.verified),
                    label: Text(
                      _processing
                          ? 'Memproses...'
                          : priority
                          ? 'Verifikasi Sekarang'
                          : 'Verifikasi',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _FinanceColors.tertiary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ] else if (status == 'PENDING')
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Aksi terkunci: event bukan PUBLISHED.',
                style: _FinanceText.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _verify(BuildContext context) async {
    setState(() => _processing = true);
    try {
      final number = await KasService().verifyPaymentManual(
        registrationId: widget.data['registrationId'].toString(),
        eventId: widget.data['eventId'].toString(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lunas. Nomor balap #${number.toString().padLeft(3, '0')} diterbitkan dan kas tercatat.',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
            backgroundColor: _FinanceColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _reject(BuildContext context) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectReasonDialog(),
    );
    if (reason == null || reason.isEmpty) return;
    setState(() => _processing = true);
    try {
      await KasService().rejectPaymentManual(
        registrationId: widget.data['registrationId'].toString(),
        eventId: widget.data['eventId']?.toString(),
        rejectionReason: reason,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bukti pembayaran ditolak dengan alasan resmi.'),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
            backgroundColor: _FinanceColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _controller = TextEditingController();
  bool _emptyError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Alasan Penolakan'),
      content: TextField(
        controller: _controller,
        maxLines: 3,
        onChanged: (_) {
          if (_emptyError) setState(() => _emptyError = false);
        },
        decoration: InputDecoration(
          hintText: 'Tulis alasan wajib...',
          errorText: _emptyError ? 'Alasan penolakan wajib diisi.' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final value = _controller.text.trim();
            if (value.isEmpty) {
              setState(() => _emptyError = true);
              return;
            }
            Navigator.pop(context, value);
          },
          child: const Text('Tolak'),
        ),
      ],
    );
  }
}

class _PaymentErrorState extends StatelessWidget {
  const _PaymentErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: _FinanceColors.error, size: 40),
          const SizedBox(height: 8),
          const Text(
            'Gagal memuat antrean pembayaran',
            style: _FinanceText.sectionTitle,
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _FinanceText.bodySmall,
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    ),
  );
}

class _PaymentEmptyState extends StatelessWidget {
  const _PaymentEmptyState();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: _FinanceColors.surfaceContainerLow,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: _FinanceColors.secondary,
              size: 29,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Belum ada antrean pembayaran',
            style: _FinanceText.sectionTitle,
          ),
          const SizedBox(height: 5),
          const Text(
            'Data transaksi dengan status ini akan muncul di sini.',
            style: _FinanceText.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _ProofThumbnail extends StatelessWidget {
  const _ProofThumbnail({required this.url});
  final String url;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: url.isEmpty
        ? const SizedBox(width: 56, height: 56, child: Icon(Icons.receipt_long))
        : Image.network(
            url,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox(
              width: 56,
              height: 56,
              child: Icon(Icons.receipt_long),
            ),
          ),
  );
}

class _QueueStatus extends StatelessWidget {
  const _QueueStatus({required this.status, required this.priority});
  final String status;
  final bool priority;
  @override
  Widget build(BuildContext context) {
    final pending = status == 'PENDING';
    final rejected = status == 'REJECTED';
    final color = pending
        ? _FinanceColors.error
        : rejected
        ? _FinanceColors.error
        : _FinanceColors.tertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (priority) ...[
            const SizedBox(
              width: 5,
              height: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _FinanceColors.error,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            pending
                ? 'PERLU DICEK'
                : rejected
                ? 'DITOLAK'
                : 'LUNAS',
            style: _FinanceText.queueStatus.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodBadge extends StatelessWidget {
  const _PaymentMethodBadge({required this.method});
  final String? method;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: _FinanceColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      (method == null || method!.isEmpty
          ? 'TRANSFER'
          : method!.replaceAll('_', ' ')),
      style: _FinanceText.method,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );
}

String _rupiah(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

class _FinanceColors {
  const _FinanceColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const muted = Color(0xFF5C3F40);
  static const tertiary = Color(0xFF006847);
  static const error = Color(0xFFBA1A1A);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _FinanceText {
  const _FinanceText._();
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const tab = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
  );
  static const tabCount = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
  );
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .35,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.muted,
  );
  static const heroTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurface,
  );
  static const registration = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.primary,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurface,
  );
  static const rider = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurface,
  );
  static const memberLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .35,
    fontWeight: FontWeight.w700,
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
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurface,
  );
  static const startNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.tertiary,
  );
  static const method = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const queueStatus = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
  );
}

class _FinanceShadows {
  const _FinanceShadows._();
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 5,
    offset: Offset(0, 2),
  );
}
