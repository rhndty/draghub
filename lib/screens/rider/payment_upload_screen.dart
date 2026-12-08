import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/event_model.dart';
import '../../models/event_registration_model.dart';
import '../../models/motorcycle_model.dart';
import '../../models/payment_config_model.dart';
import '../../services/supabase_storage_service.dart';
import '../../services/payment_config_service.dart';
import '../../services/registration_service.dart';
import '../../theme/app_theme.dart';

/// Payment proof upload for new registrations and rejected-proof resubmissions.
class PaymentUploadScreen extends StatefulWidget {
  const PaymentUploadScreen({
    super.key,
    required this.event,
    this.motorcycle,
    this.registration,
  });

  final EventModel event;
  final MotorcycleModel? motorcycle;
  final EventRegistrationModel? registration;

  bool get isReupload => registration != null;

  @override
  State<PaymentUploadScreen> createState() => _PaymentUploadScreenState();
}

class _PaymentUploadScreenState extends State<PaymentUploadScreen> {
  static const _virtualAccount = '883019284412';
  final _picker = ImagePicker();
  final _registrationService = RegistrationService();

  Uint8List? _proofBytes;
  bool _submitting = false;
  bool _copied = false;

  Future<void> _pickProof() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1600,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        _showMessage('Ukuran bukti pembayaran maksimal 5MB.', isError: true);
        return;
      }
      if (!mounted) return;
      setState(() => _proofBytes = bytes);
    } catch (error) {
      _showMessage('Bukti pembayaran gagal dipilih: $error', isError: true);
    }
  }

  Future<void> _copyAccount(String virtualAccount) async {
    final target = virtualAccount.trim().isEmpty
        ? _virtualAccount
        : virtualAccount.trim();
    await Clipboard.setData(ClipboardData(text: target));
    if (!mounted) return;
    setState(() => _copied = true);
    _showMessage('Nomor rekening berhasil disalin.');
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _submit() async {
    final bytes = _proofBytes;
    if (bytes == null) {
      _showMessage('Unggah bukti transfer terlebih dahulu.', isError: true);
      return;
    }

    if (!widget.isReupload && widget.motorcycle == null) {
      _showMessage('Data motor terpilih tidak ditemukan.', isError: true);
      return;
    }

    setState(() => _submitting = true);
    try {
      final proofUrl = await SupabaseStorageService.uploadBytes(
        bytes: bytes,
        folder: 'payment_proofs',
        fileName: widget.isReupload
            ? 'reupload_${widget.registration!.registrationId}_${DateTime.now().millisecondsSinceEpoch}'
            : 'payment_${widget.event.eventId}_${FirebaseAuth.instance.currentUser?.uid}_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (widget.isReupload) {
        await _registrationService.reuploadPaymentProof(
          registrationId: widget.registration!.registrationId,
          newPaymentProofUrl: proofUrl,
        );
      } else {
        await _registrationService.registerForEvent(
          event: widget.event,
          bike: widget.motorcycle!,
          paymentProofUrl: proofUrl,
          riderName:
              FirebaseAuth.instance.currentUser?.displayName ?? 'Pembalap',
        );
      }

      if (!mounted) return;
      _showMessage(
        widget.isReupload
            ? 'Bukti baru terkirim dan menunggu verifikasi Bendahara.'
            : 'Pendaftaran diajukan dengan status PENDING. Menunggu verifikasi Bendahara.',
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      _showMessage(
        'Bukti pembayaran gagal diproses: ${error.toString().replaceFirst('Exception: ', '')}',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? _PaymentColors.error
            : _PaymentColors.tertiary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final registration = widget.registration;
    final isRejected = registration?.paymentStatus == PaymentStatus.rejected;
    final isPending = registration?.paymentStatus == PaymentStatus.pending;

    return Scaffold(
      backgroundColor: _PaymentColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _PaymentHeader(onBack: () => Navigator.of(context).maybePop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _RegistrationQuickStatus(
                    registration: registration,
                    event: widget.event,
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<PaymentConfigModel>(
                    stream: PaymentConfigService().getConfigStream(),
                    builder: (context, configSnapshot) {
                      final config =
                          configSnapshot.data ?? const PaymentConfigModel();
                      return _PaymentInstructions(
                        event: widget.event,
                        config: config,
                        copied: _copied,
                        onCopy: () => _copyAccount(config.virtualAccount),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  _ProofUploadCard(
                    proofBytes: _proofBytes,
                    previousProofUrl: registration?.paymentProofUrl,
                    isReupload: widget.isReupload,
                    onPick: _submitting ? null : _pickProof,
                  ),
                  const SizedBox(height: 12),
                  _VerificationStatusSection(
                    isPending: isPending,
                    isRejected: isRejected,
                    rejectionReason: registration?.paymentRejectionReason,
                    isReupload: widget.isReupload,
                    onReupload: _pickProof,
                  ),
                  const SizedBox(height: 12),
                  const _SupportSection(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _UploadBottomBar(
        submitting: _submitting,
        hasProof: _proofBytes != null,
        isReupload: widget.isReupload,
        onSubmit: _submit,
      ),
    );
  }
}

class _PaymentHeader extends StatelessWidget {
  const _PaymentHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xE6FFFFFF),
        boxShadow: [_PaymentShadows.topBar],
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
                Text('DRAGHUB RIDER', style: _PaymentTextStyles.brand),
                Text('Pembayaran Event', style: _PaymentTextStyles.topTitle),
              ],
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _PaymentColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, size: 18, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _RegistrationQuickStatus extends StatelessWidget {
  const _RegistrationQuickStatus({
    required this.registration,
    required this.event,
  });

  final EventRegistrationModel? registration;
  final EventModel event;

  @override
  Widget build(BuildContext context) {
    final id =
        registration?.registrationId ??
        '#DH-${event.eventId.length > 8 ? event.eventId.substring(0, 8) : event.eventId}';
    final className = event.className.trim().isNotEmpty
        ? event.className
        : '${event.vehicleType} ${_number(event.maxPistonDiameterMm)} mm';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _PaymentColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              children: [
                const SizedBox(
                  width: 10,
                  height: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _PaymentColors.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'REG-ID: $id',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _PaymentTextStyles.registrationId,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Kelas: $className',
              maxLines: 1,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: _PaymentTextStyles.smallMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentInstructions extends StatelessWidget {
  const _PaymentInstructions({
    required this.event,
    required this.config,
    required this.copied,
    required this.onCopy,
  });

  final EventModel event;
  final PaymentConfigModel config;
  final bool copied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return _PaymentCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'TOTAL TAGIHAN REGISTRASI',
                  style: _PaymentTextStyles.smallMutedBold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _PaymentColors.pendingLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.schedule,
                      size: 14,
                      color: _PaymentColors.pendingText,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Menunggu pembayaran',
                      style: _PaymentTextStyles.pendingSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _currency(event.registrationFee),
            style: _PaymentTextStyles.amount,
          ),
          const SizedBox(height: 2),
          const Text(
            'Biaya resmi scrutineering, asuransi paddock, dan tiket masuk pitlane.',
            style: _PaymentTextStyles.bodySmall,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _PaymentColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _PaymentColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: const [_PaymentShadows.small],
                      ),
                      child: Center(
                        child: Text(
                          config.bankName,
                          style: _PaymentTextStyles.bankMark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        config.bankName,
                        style: _PaymentTextStyles.bankName,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _PaymentColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'MANUAL',
                        style: _PaymentTextStyles.automatic,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nomor Rekening Virtual:',
                            style: _PaymentTextStyles.bodySmall,
                          ),
                          SizedBox(height: 2),
                          Text(
                            config.virtualAccount.isEmpty
                                ? 'VA belum dikonfigurasi'
                                : config.virtualAccount,
                            style: _PaymentTextStyles.accountNumber,
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onCopy,
                      icon: Icon(
                        copied ? Icons.check : Icons.content_copy,
                        size: 16,
                      ),
                      label: Text(copied ? 'Tersalin!' : 'Salin'),
                      style: TextButton.styleFrom(
                        foregroundColor: _PaymentColors.primary,
                        backgroundColor: _PaymentColors.surfaceContainerLowest,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
                if (config.qrisImageUrl != null &&
                    config.qrisImageUrl!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('QRIS', style: _PaymentTextStyles.smallMutedBold),
                  const SizedBox(height: 6),
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        config.qrisImageUrl!,
                        width: 190,
                        height: 190,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Center(
                    child: Text(
                      'Scan dengan mobile banking atau e-wallet',
                      style: _PaymentTextStyles.bodySmall,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.badge,
                      size: 15,
                      color: _PaymentColors.onSurfaceVariant,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: 'A/N: '),
                            TextSpan(
                              text: config.accountName,
                              style: TextStyle(
                                color: _PaymentColors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        style: _PaymentTextStyles.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProofUploadCard extends StatelessWidget {
  const _ProofUploadCard({
    required this.proofBytes,
    required this.previousProofUrl,
    required this.isReupload,
    required this.onPick,
  });

  final Uint8List? proofBytes;
  final String? previousProofUrl;
  final bool isReupload;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final hasPrevious =
        previousProofUrl != null && previousProofUrl!.isNotEmpty;
    return _PaymentCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bukti Pembayaran',
                      style: _PaymentTextStyles.sectionTitle,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Format JPG/PNG (Maks. 5MB)',
                      style: _PaymentTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              if (proofBytes != null || hasPrevious)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _PaymentColors.tertiaryFixed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 14,
                        color: _PaymentColors.onTertiaryFixed,
                      ),
                      SizedBox(width: 4),
                      Text('TERLAMPIR', style: _PaymentTextStyles.legalBadge),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (proofBytes != null)
            _ImageProofPreview(proofBytes: proofBytes!, onPick: onPick)
          else if (hasPrevious)
            _ExistingProofPreview(imageUrl: previousProofUrl!, onPick: onPick)
          else
            _DashedUploadArea(onPick: onPick),
          if (isReupload) ...[
            const SizedBox(height: 8),
            const Text(
              'Pilih bukti baru yang jelas dan menampilkan tanggal serta nominal transfer.',
              style: _PaymentTextStyles.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _DashedUploadArea extends StatelessWidget {
  const _DashedUploadArea({required this.onPick});

  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedBorderPainter(),
      child: Material(
        color: _PaymentColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: _PaymentColors.surfaceContainerLowest,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.cloud_upload,
                      size: 28,
                      color: _PaymentColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Unggah Bukti Transfer',
                    style: _PaymentTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Ketuk untuk memilih gambar dari galeri perangkat.',
                    textAlign: TextAlign.center,
                    style: _PaymentTextStyles.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: onPick,
                    icon: const Icon(Icons.photo_camera, size: 18),
                    label: const Text('Pilih Foto Bukti'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _PaymentColors.primary,
                      side: const BorderSide(color: _PaymentColors.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageProofPreview extends StatelessWidget {
  const _ImageProofPreview({required this.proofBytes, required this.onPick});

  final Uint8List proofBytes;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Image.memory(
            proofBytes,
            width: double.infinity,
            height: 220,
            fit: BoxFit.cover,
          ),
          Positioned(top: 12, right: 12, child: _SentStamp()),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Bukti siap dikirim',
                  style: _PaymentTextStyles.previewLabel,
                ),
                TextButton.icon(
                  onPressed: onPick,
                  icon: const Icon(Icons.photo_camera, size: 16),
                  label: const Text('Ganti Foto'),
                  style: TextButton.styleFrom(
                    backgroundColor: _PaymentColors.surfaceContainerLowest,
                    foregroundColor: _PaymentColors.onSurface,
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

class _ExistingProofPreview extends StatelessWidget {
  const _ExistingProofPreview({required this.imageUrl, required this.onPick});

  final String imageUrl;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _PaymentColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              imageUrl,
              width: double.infinity,
              height: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(
                height: 120,
                child: Center(child: Icon(Icons.receipt_long, size: 40)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SentStamp(),
              TextButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.photo_camera, size: 16),
                label: const Text('Ganti Foto Bukti'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SentStamp extends StatelessWidget {
  const _SentStamp();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _PaymentColors.tertiary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.verified, size: 16, color: _PaymentColors.tertiary),
          SizedBox(width: 4),
          Text('TERKIRIM', style: _PaymentTextStyles.sentStamp),
        ],
      ),
    );
  }
}

class _VerificationStatusSection extends StatelessWidget {
  const _VerificationStatusSection({
    required this.isPending,
    required this.isRejected,
    required this.rejectionReason,
    required this.isReupload,
    required this.onReupload,
  });

  final bool isPending;
  final bool isRejected;
  final String? rejectionReason;
  final bool isReupload;
  final VoidCallback onReupload;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              'Status Verifikasi Paddock',
              style: _PaymentTextStyles.sectionTitle,
            ),
            Text('Update: Baru Saja', style: _PaymentTextStyles.smallMuted),
          ],
        ),
        const SizedBox(height: 8),
        if (isPending || !isRejected)
          const _PendingStatusCard()
        else
          _RejectedStatusCard(
            rejectionReason: rejectionReason,
            onReupload: onReupload,
          ),
      ],
    );
  }
}

class _PendingStatusCard extends StatelessWidget {
  const _PendingStatusCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PaymentColors.pendingLight,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_PaymentShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _PaymentColors.pendingBadge,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(
                        Icons.autorenew,
                        size: 16,
                        color: _PaymentColors.pendingText,
                      ),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'MENUNGGU VERIFIKASI (PENDING)',
                          style: _PaymentTextStyles.pendingBadge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'EST. 5–15 Mnt',
                style: _PaymentTextStyles.pendingEstimate,
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Bendahara dan Scrutineer resmi sedang mencocokkan mutasi kas masuk dengan nomor registrasi Anda. Sistem akan menerbitkan Barcode Paddock Pass setelah verifikasi selesai.',
            style: _PaymentTextStyles.pendingBody,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.info, size: 16, color: _PaymentColors.pendingText),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Jam operasional pitlane timekeeper: 08:00–18:00 WIB',
                  style: _PaymentTextStyles.pendingSmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RejectedStatusCard extends StatelessWidget {
  const _RejectedStatusCard({
    required this.rejectionReason,
    required this.onReupload,
  });

  final String? rejectionReason;
  final VoidCallback onReupload;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PaymentColors.rejectedLight,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_PaymentShadows.small],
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
                  color: _PaymentColors.rejectedBadge,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.cancel,
                      size: 16,
                      color: _PaymentColors.rejectedText,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'DITOLAK (REJECTED)',
                      style: _PaymentTextStyles.rejectedBadge,
                    ),
                  ],
                ),
              ),
              const Text(
                'Tinjau Kesalahan',
                style: _PaymentTextStyles.rejectedLabel,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _PaymentColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [_PaymentShadows.inner],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.warning,
                      size: 14,
                      color: _PaymentColors.rejectedText,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'CATATAN RESMI BENDAHARA:',
                      style: _PaymentTextStyles.rejectedLabel,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  rejectionReason?.trim().isNotEmpty == true
                      ? rejectionReason!.trim()
                      : 'Bukti pembayaran perlu diperiksa kembali. Silakan unggah bukti yang jelas dan sesuai nominal tagihan.',
                  style: _PaymentTextStyles.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onReupload,
              icon: const Icon(Icons.upload, size: 18),
              label: const Text('Unggah Ulang Bukti Pembayaran'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _PaymentColors.primaryContainer,
                foregroundColor: _PaymentColors.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: _PaymentTextStyles.button,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportSection extends StatelessWidget {
  const _SupportSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.chat, color: _PaymentColors.tertiary),
            label: const Text('Hubungi Bendahara / CS Panitia via WhatsApp'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _PaymentColors.onSurface,
              backgroundColor: _PaymentColors.surfaceContainerLowest,
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Pusat Layanan DragHub siap membantu kendala validasi transfer Anda 24/7.',
          textAlign: TextAlign.center,
          style: _PaymentTextStyles.supportCaption,
        ),
      ],
    );
  }
}

class _UploadBottomBar extends StatelessWidget {
  const _UploadBottomBar({
    required this.submitting,
    required this.hasProof,
    required this.isReupload,
    required this.onSubmit,
  });

  final bool submitting;
  final bool hasProof;
  final bool isReupload;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    if (!isReupload && !hasProof) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: submitting || !hasProof ? null : onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: _PaymentColors.primaryContainer,
              foregroundColor: _PaymentColors.onPrimary,
              disabledBackgroundColor: _PaymentColors.surfaceContainerHigh,
              disabledForegroundColor: _PaymentColors.onSurfaceVariant,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              textStyle: _PaymentTextStyles.button,
            ),
            child: Text(
              submitting
                  ? 'Mengirim bukti...'
                  : isReupload
                  ? 'Kirim Ulang Bukti Pembayaran'
                  : 'Kirim Bukti Pembayaran',
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 16.0;
    const dash = 7.0;
    const gap = 5.0;
    final paint = Paint()
      ..color = _PaymentColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          const Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) => false;
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.child, required this.padding});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: const BoxDecoration(
        color: _PaymentColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [_PaymentShadows.small],
      ),
      child: child,
    );
  }
}

String _currency(int amount) =>
    'Rp ${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

String _number(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

class _PaymentColors {
  const _PaymentColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const secondary = Color(0xFF006398);
  static const secondaryContainer = Color(0xFF5BB8FE);
  static const tertiary = Color(0xFF006847);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const onTertiaryFixed = Color(0xFF002113);
  static const outline = Color(0xFF906F70);
  static const error = Color(0xFFBA1A1A);
  static const pendingLight = Color(0xFFFFF8E1);
  static const pendingBadge = Color(0xFFFFECB3);
  static const pendingText = Color(0xFF795548);
  static const rejectedLight = Color(0xFFFFF1F0);
  static const rejectedBadge = Color(0xFFFFDAD6);
  static const rejectedText = Color(0xFF93000A);
}

class _PaymentTextStyles {
  const _PaymentTextStyles._();

  static const brand = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.primary,
  );
  static const topTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurface,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _PaymentColors.onSurface,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const smallMutedBold = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const registrationId = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.secondary,
  );
  static const amount = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 36,
    height: 44 / 36,
    letterSpacing: -1.08,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.primaryContainer,
  );
  static const bankMark = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.secondary,
  );
  static const bankName = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurface,
  );
  static const automatic = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const accountNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: 1.2,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.onSurface,
  );
  static const legalBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.onTertiaryFixed,
  );
  static const previewLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const sentStamp = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.tertiary,
  );
  static const pendingSmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _PaymentColors.pendingText,
  );
  static const pendingBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.pendingText,
  );
  static const pendingEstimate = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.pendingText,
  );
  static const pendingBody = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: Color(0xFF4E342E),
  );
  static const rejectedBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.rejectedText,
  );
  static const rejectedLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _PaymentColors.rejectedText,
  );
  static const supportCaption = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 11,
    height: 16 / 11,
    color: _PaymentColors.onSurfaceVariant,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w700,
  );
}

class _PaymentShadows {
  const _PaymentShadows._();

  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const inner = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const topBar = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 8,
    offset: Offset(0, 1),
  );
}
