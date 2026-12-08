import 'package:flutter/material.dart';

import '../../../models/event_model.dart';
import '../../../services/event_service.dart';
import '../../../services/kas_service.dart';
import '../../../theme/app_theme.dart';

class PaymentDetailVerificationScreen extends StatefulWidget {
  const PaymentDetailVerificationScreen({
    super.key,
    required this.data,
    required this.status,
  });

  final Map<String, dynamic> data;
  final String status;

  @override
  State<PaymentDetailVerificationScreen> createState() =>
      _PaymentDetailVerificationScreenState();
}

class _PaymentDetailVerificationScreenState
    extends State<PaymentDetailVerificationScreen> {
  bool _processing = false;
  late final Future<EventModel?> _eventFuture;

  @override
  void initState() {
    super.initState();
    final eventId = widget.data['eventId']?.toString() ?? '';
    _eventFuture = EventService().getEventById(eventId);
  }

  Future<void> _verify(EventModel event) async {
    setState(() => _processing = true);
    try {
      final number = await KasService().verifyPaymentManual(
        registrationId: widget.data['registrationId'].toString(),
        eventId: event.eventId,
      );
      if (!mounted) return;
      _message(
        'Lunas. Nomor balap #${number.toString().padLeft(3, '0')} diterbitkan.',
      );
      Navigator.pop(context);
    } catch (error) {
      if (mounted) _message(error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _reject(EventModel event) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _PaymentColors.surface,
      builder: (_) => const _RejectReasonSheet(),
    );
    if (reason == null || reason.trim().isEmpty) return;

    setState(() => _processing = true);
    try {
      await KasService().rejectPaymentManual(
        registrationId: widget.data['registrationId'].toString(),
        eventId: event.eventId,
        rejectionReason: reason,
      );
      if (!mounted) return;
      _message('Bukti transfer ditolak dengan alasan resmi.');
      Navigator.pop(context);
    } catch (error) {
      if (mounted) _message(error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? _PaymentColors.error : _PaymentColors.tertiary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PaymentColors.surface,
      appBar: AppBar(
        title: Row(
          children: [
            const Flexible(
              child: Text(
                'Detail Validasi Pembayaran',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _PaymentColors.primaryFixed,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text('BENDAHARA', style: _PaymentTextStyles.badge),
            ),
          ],
        ),
      ),
      body: FutureBuilder<EventModel?>(
        future: _eventFuture,
        builder: (context, snapshot) {
          final event = snapshot.data;
          final published = event?.status == 'PUBLISHED';
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _RegistrationCard(data: widget.data, event: event),
              const SizedBox(height: 12),
              _ProofCard(
                url: widget.data['paymentProofUrl']?.toString() ?? '',
                status: widget.status,
              ),
              const SizedBox(height: 12),
              _IntegrityNotice(),
              const SizedBox(height: 12),
              _ActionCard(
                enabled:
                    published && widget.status == 'PENDING' && !_processing,
                processing: _processing,
                onVerify: event == null ? null : () => _verify(event),
                onReject: event == null ? null : () => _reject(event),
                lockedReason: published
                    ? null
                    : 'Event bukan PUBLISHED. Aksi transaksi terkunci.',
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RejectReasonSheet extends StatefulWidget {
  const _RejectReasonSheet();

  @override
  State<_RejectReasonSheet> createState() => _RejectReasonSheetState();
}

class _RejectReasonSheetState extends State<_RejectReasonSheet> {
  final _controller = TextEditingController();
  bool _emptyError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _emptyError = true);
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        20,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.error, color: _PaymentColors.error),
              SizedBox(width: 8),
              Text('Tolak Bukti Transfer', style: _PaymentTextStyles.title),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Alasan penolakan akan dikirim kepada rider. Alasan wajib diisi.',
            style: _PaymentTextStyles.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 4,
            maxLength: 250,
            onChanged: (_) {
              if (_emptyError) setState(() => _emptyError = false);
            },
            decoration: InputDecoration(
              labelText: 'Catatan Resmi untuk Rider',
              hintText: 'Contoh: Nominal transfer tidak sesuai tagihan...',
              errorText: _emptyError ? 'Alasan penolakan wajib diisi.' : null,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.send),
                  label: const Text('Tolak & Kirim'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RegistrationCard extends StatelessWidget {
  const _RegistrationCard({required this.data, required this.event});
  final Map<String, dynamic> data;
  final EventModel? event;
  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${data['registrationId'] ?? '-'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _PaymentTextStyles.registration,
                ),
              ),
              const SizedBox(width: 8),
              const Flexible(child: _Pill(text: 'REGISTRASI EVENT')),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NAMA ANGGOTA',
                      style: _PaymentTextStyles.smallMuted,
                    ),
                    Text(
                      data['memberName']?.toString() ??
                          data['riderName']?.toString() ??
                          'Anggota',
                      style: _PaymentTextStyles.rider,
                    ),
                    Text(
                      data['teamName']?.toString() ?? 'Tim balap resmi',
                      style: _PaymentTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.sports_motorsports, color: _PaymentColors.muted),
            ],
          ),
          const SizedBox(height: 10),
          _DetailLine(
            icon: Icons.flag_circle,
            label: 'Event',
            value: data['eventTitle']?.toString() ?? 'Event DragHub',
          ),
          _DetailLine(
            icon: Icons.two_wheeler,
            label: 'Motor',
            value: data['bikeName']?.toString() ?? 'Motor balap',
          ),
          _DetailLine(
            icon: Icons.tune,
            label: 'Tipe kendaraan',
            value: data['vehicleType']?.toString() ?? '-',
          ),
          _DetailLine(
            icon: Icons.straighten,
            label: 'Diameter piston',
            value: '${data['pistonDiameterMm'] ?? '-'} mm',
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _PaymentColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tagihan Wajib Pendaftaran',
                  style: _PaymentTextStyles.bodySmall,
                ),
                Text(
                  _rupiah(
                    event?.registrationFee ??
                        (data['registrationFee'] as num?)?.toInt() ??
                        0,
                  ),
                  style: _PaymentTextStyles.amountSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProofCard extends StatelessWidget {
  const _ProofCard({required this.url, required this.status});
  final String url;
  final String status;
  @override
  Widget build(BuildContext context) {
    return _CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long, color: _PaymentColors.primary),
              const SizedBox(width: 6),
              const Text('Bukti Mutasi Pembayaran', style: _PaymentTextStyles.title),
              const Spacer(),
              _Pill(text: status),
            ],
          ),
          const SizedBox(height: 10),
          if (url.isEmpty)
            const SizedBox(
              height: 240,
              child: Center(child: Text('Bukti transfer tidak tersedia.')),
            )
          else
            GestureDetector(
              onTap: () => _showZoom(context),
              child: Container(
                height: 280,
                decoration: BoxDecoration(
                  color: _PaymentColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: FilledButton.icon(
                        onPressed: () => _showZoom(context),
                        icon: const Icon(Icons.zoom_in),
                        label: const Text('Perbesar Gambar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showZoom(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4,
          child: Image.network(url),
        ),
      ),
    );
  }
}

class _IntegrityNotice extends StatelessWidget {
  const _IntegrityNotice();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _PaymentColors.secondaryFixed,
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.security, size: 20, color: _PaymentColors.secondary),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Verifikasi mutasi rekening riil sebelum menyetujui. Setelah dikonfirmasi, sistem menerbitkan nomor start dan mengunci alokasi kuota paddock.',
            style: _PaymentTextStyles.bodySmall,
          ),
        ),
      ],
    ),
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.enabled,
    required this.processing,
    required this.onVerify,
    required this.onReject,
    this.lockedReason,
  });
  final bool enabled;
  final bool processing;
  final VoidCallback? onVerify;
  final VoidCallback? onReject;
  final String? lockedReason;
  @override
  Widget build(BuildContext context) => _CardSurface(
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: enabled ? onReject : null,
                icon: const Icon(Icons.close),
                label: const Text('Tolak Bukti'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _PaymentColors.primary,
                  side: const BorderSide(color: _PaymentColors.primary),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: enabled ? onVerify : null,
                icon: processing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.verified),
                label: const Text('Konfirmasi & Terbitkan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _PaymentColors.tertiary,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
        if (lockedReason != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(lockedReason!, style: _PaymentTextStyles.bodySmall),
          ),
        const SizedBox(height: 6),
        const Text(
          'ID Petugas: BENDAHARA • Terhubung ke Server Race Control',
          style: _PaymentTextStyles.smallMuted,
        ),
      ],
    ),
  );
}

class _CardSurface extends StatelessWidget {
  const _CardSurface({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: const BoxDecoration(
      color: _PaymentColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_PaymentShadows.card],
    ),
    child: child,
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      children: [
        Icon(icon, size: 17, color: _PaymentColors.secondary),
        const SizedBox(width: 6),
        Text('$label: ', style: _PaymentTextStyles.bodySmall),
        Expanded(child: Text(value, style: _PaymentTextStyles.label)),
      ],
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: _PaymentColors.primaryFixed,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(text, style: _PaymentTextStyles.badge),
  );
}

String _rupiah(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

class _PaymentColors {
  const _PaymentColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const tertiary = Color(0xFF006847);
  static const error = Color(0xFFBA1A1A);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const muted = Color(0xFF5C3F40);
}

class _PaymentTextStyles {
  const _PaymentTextStyles._();
  static const title = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const registration = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.primary,
  );
  static const rider = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const label = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const amountSmall = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.primary,
  );
  static const badge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.primary,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.muted,
  );
}

class _PaymentShadows {
  const _PaymentShadows._();
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 5,
    offset: Offset(0, 2),
  );
}
