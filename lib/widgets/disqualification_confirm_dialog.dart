import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class DisqualificationDecision {
  const DisqualificationDecision({
    required this.measuredPistonMm,
    required this.reason,
  });

  final double measuredPistonMm;
  final String reason;
}

class DisqualificationConfirmDialog extends StatefulWidget {
  const DisqualificationConfirmDialog({
    super.key,
    required this.riderName,
    required this.startNumber,
    required this.measuredPistonMm,
    required this.maximumPistonDiameterMm,
  });

  final String riderName;
  final int? startNumber;
  final double measuredPistonMm;
  final double maximumPistonDiameterMm;

  static Future<DisqualificationDecision?> show(
    BuildContext context, {
    required String riderName,
    required int? startNumber,
    required double measuredPistonMm,
    required double maximumPistonDiameterMm,
  }) {
    return showDialog<DisqualificationDecision>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DisqualificationConfirmDialog(
        riderName: riderName,
        startNumber: startNumber,
        measuredPistonMm: measuredPistonMm,
        maximumPistonDiameterMm: maximumPistonDiameterMm,
      ),
    );
  }

  @override
  State<DisqualificationConfirmDialog> createState() =>
      _DisqualificationConfirmDialogState();
}

class _DisqualificationConfirmDialogState
    extends State<DisqualificationConfirmDialog> {
  final _reasonController = TextEditingController();
  bool _witnessConfirmed = true;

  double get _overspec =>
      widget.measuredPistonMm - widget.maximumPistonDiameterMm;

  bool get _canConfirm =>
      _witnessConfirmed && _reasonController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _reasonController.addListener(_onReasonChanged);
  }

  void _onReasonChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _reasonController.removeListener(_onReasonChanged);
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final number = widget.startNumber == null
        ? '#---'
        : '#${widget.startNumber!.toString().padLeft(3, '0')}';

    return Dialog(
      backgroundColor: _DqColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Column(
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ContextHeader(),
                    const SizedBox(height: 12),
                    _EvidenceCard(
                      number: number,
                      riderName: widget.riderName,
                      measured: widget.measuredPistonMm,
                      limit: widget.maximumPistonDiameterMm,
                      overspec: _overspec,
                    ),
                    const SizedBox(height: 12),
                    _OfficialNote(controller: _reasonController),
                    const SizedBox(height: 10),
                    _WitnessConfirmation(
                      value: _witnessConfirmed,
                      onChanged: (value) =>
                          setState(() => _witnessConfirmed = value ?? false),
                    ),
                    const SizedBox(height: 10),
                    const _AppealNotice(),
                    const SizedBox(height: 8),
                    const _AuditProtocolFooter(),
                  ],
                ),
              ),
            ),
            _DialogActions(
              enabled: _canConfirm,
              onCancel: () => Navigator.of(context).pop(),
              onConfirm: () {
                if (!_canConfirm) return;
                Navigator.of(context).pop(
                  DisqualificationDecision(
                    measuredPistonMm: widget.measuredPistonMm,
                    reason: _reasonController.text.trim(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ContextHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _DqColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_DqShadows.small],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 58,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: _DqColors.surfaceContainerHigh),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x668C3547), Color(0xCCFFFFFF)],
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE6FFFFFF),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [_DqShadows.small],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.gavel, size: 14, color: _DqColors.primary),
                        SizedBox(width: 4),
                        Text('SCRUTINEERING RESMI', style: _DqText.pill),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _DqColors.primaryFixed,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: const [_DqShadows.medium],
                    ),
                    child: const Icon(
                      Icons.dangerous,
                      size: 32,
                      color: _DqColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _DqColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.circle, size: 8, color: _DqColors.primary),
                        SizedBox(width: 5),
                        Text('TINDAKAN DISIPLIN BALAP', style: _DqText.pillRed),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'KONFIRMASI DISKUALIFIKASI PEMBALAP',
                    textAlign: TextAlign.center,
                    style: _DqText.dialogTitle,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tindakan ini mengunci status pembalap dan membatalkan keikutsertaan di seluruh heat balap.',
                    textAlign: TextAlign.center,
                    style: _DqText.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceCard extends StatelessWidget {
  const _EvidenceCard({
    required this.number,
    required this.riderName,
    required this.measured,
    required this.limit,
    required this.overspec,
  });

  final String number;
  final String riderName;
  final double measured;
  final double limit;
  final double overspec;

  @override
  Widget build(BuildContext context) {
    final deviation = limit == 0 ? 0.0 : overspec / limit * 100;
    final progress = limit <= 0
        ? 0.0
        : (limit / (limit + overspec)).clamp(0.0, 1.0);
    return Container(
      decoration: BoxDecoration(
        color: _DqColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_DqShadows.small],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: _DqColors.primary.withValues(alpha: 0.05),
            child: Row(
              children: const [
                Icon(Icons.verified, size: 18, color: _DqColors.primary),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'BUKTI PENGUKURAN TEKNIS',
                    style: _DqText.evidenceTitle,
                  ),
                ),
                Text('DOC-DSQ • SCRUT', style: _DqText.documentId),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _DqColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _DqColors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(number, style: _DqText.raceNumber),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(riderName, style: _DqText.riderName),
                            const Text(
                              'Kendaraan terdaftar • Scrut 01',
                              style: _DqText.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const _ScrutBadge(),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        label: 'REGULASI EVENT',
                        value: 'Maks. ${_mm(limit)}',
                        safe: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _MetricCard(
                        label: 'TERUKUR AKTUAL',
                        value: '${_mm(measured)} mm',
                        danger: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _DqColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Deviasi Toleransi Piston',
                            style: _DqText.bodySmall,
                          ),
                          Text(
                            '+${deviation.toStringAsFixed(2)}% Melebihi Batas',
                            style: _DqText.deviation,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: SizedBox(
                          height: 10,
                          child: Stack(
                            children: [
                              const ColoredBox(
                                color: _DqColors.surfaceContainerHigh,
                              ),
                              FractionallySizedBox(
                                widthFactor: progress,
                                child: const ColoredBox(
                                  color: _DqColors.secondary,
                                ),
                              ),
                              Positioned(
                                right: 0,
                                top: 0,
                                bottom: 0,
                                width: (1 - progress) * 100,
                                child: const ColoredBox(
                                  color: _DqColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('0,0 mm', style: _DqText.scale),
                          Text(
                            'Batas ${_mm(limit)} mm',
                            style: _DqText.scaleSafe,
                          ),
                          Text(
                            'Aktual ${_mm(measured)} mm',
                            style: _DqText.scaleDanger,
                          ),
                        ],
                      ),
                    ],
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

class _ScrutBadge extends StatelessWidget {
  const _ScrutBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: _DqColors.primaryFixed,
      borderRadius: BorderRadius.circular(5),
    ),
    child: const Text('SCRUT', style: _DqText.scrutBadge),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    this.safe = false,
    this.danger = false,
  });
  final String label, value;
  final bool safe, danger;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: danger
          ? _DqColors.primary.withValues(alpha: 0.05)
          : _DqColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: danger ? _DqText.metricLabelDanger : _DqText.metricLabel,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: danger ? _DqText.metricValueDanger : _DqText.metricValue,
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(
              danger ? Icons.error : Icons.check_circle,
              size: 14,
              color: danger ? _DqColors.error : _DqColors.tertiary,
            ),
            const SizedBox(width: 3),
            Text(
              danger
                  ? 'Overspec'
                  : safe
                  ? 'Batas Toleransi'
                  : 'Sesuai Regulasi',
              style: danger ? _DqText.metricHintDanger : _DqText.metricHintSafe,
            ),
          ],
        ),
      ],
    ),
  );
}

class _OfficialNote extends StatelessWidget {
  const _OfficialNote({required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _DqColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [_DqShadows.small],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Expanded(
              child: Text(
                'Catatan Resmi Berita Acara Pelanggaran',
                style: _DqText.noteTitle,
              ),
            ),
            Text('*WAJIB', style: _DqText.required),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Pernyataan ini akan dicantumkan secara permanen pada lembar berita acara balap resmi.',
          style: _DqText.bodySmall,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          minLines: 4,
          maxLines: 5,
          maxLength: 500,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Tuliskan berita acara inspeksi teknis...',
            filled: true,
            fillColor: _DqColors.surfaceContainerLow,
            border: OutlineInputBorder(
              borderSide: BorderSide.none,
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
          ),
        ),
      ],
    ),
  );
}

class _WitnessConfirmation extends StatelessWidget {
  const _WitnessConfirmation({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool?> onChanged;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!value),
    borderRadius: BorderRadius.circular(8),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _DqColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: value,
            onChanged: onChanged,
            activeColor: _DqColors.primary,
            visualDensity: VisualDensity.compact,
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pernyataan Saksi Pengukuran', style: _DqText.noteTitle),
                SizedBox(height: 3),
                Text(
                  'Saya menyatakan pengukuran telah disaksikan oleh pembalap/mekanik bersangkutan secara transparan.',
                  style: _DqText.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AppealNotice extends StatelessWidget {
  const _AppealNotice();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _DqColors.secondaryFixed.withValues(alpha: .35),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        CircleAvatar(
          radius: 16,
          backgroundColor: _DqColors.secondary,
          child: Icon(Icons.info, size: 18, color: Colors.white),
        ),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hak Regulasi Pembalap', style: _DqText.noteTitle),
              SizedBox(height: 2),
              Text(
                'Pembalap memiliki hak mengajukan banding ukur ulang kepada Ketua Umum sebelum Heat 1 dimulai.',
                style: _DqText.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DialogActions extends StatelessWidget {
  const _DialogActions({
    required this.enabled,
    required this.onCancel,
    required this.onConfirm,
  });
  final bool enabled;
  final VoidCallback onCancel, onConfirm;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: const BoxDecoration(
      color: _DqColors.surfaceContainerLow,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: enabled ? onConfirm : null,
            icon: const Icon(Icons.gavel),
            label: const Text('Tetapkan Diskualifikasi & Terbitkan BA'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _DqColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _DqColors.surfaceContainerHigh,
              disabledForegroundColor: _DqColors.onSurfaceVariant,
              textStyle: _DqText.actionButton,
            ),
          ),
        ),
        const SizedBox(height: 7),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton.icon(
            onPressed: onCancel,
            icon: const Icon(Icons.replay),
            label: const Text('Batal / Ukur Ulang'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _DqColors.onSurfaceVariant,
              backgroundColor: _DqColors.surfaceContainerLowest,
              side: BorderSide.none,
              textStyle: _DqText.actionButton,
            ),
          ),
        ),
        const SizedBox(height: 5),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 13, color: _DqColors.onSurfaceVariant),
            SizedBox(width: 4),
            Text(
              'DragHub Secure Race Governance Protocol v2.4',
              style: _DqText.footer,
            ),
          ],
        ),
      ],
    ),
  );
}

String _mm(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

class _DqColors {
  const _DqColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const tertiary = Color(0xFF006847);
  static const error = Color(0xFFBA1A1A);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _AuditProtocolFooter extends StatelessWidget {
  const _AuditProtocolFooter();
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.lock, size: 13, color: _DqColors.onSurfaceVariant),
      SizedBox(width: 4),
      Text(
        'DragHub Secure Race Governance Protocol v2.4',
        style: _DqText.footer,
      ),
    ],
  );
}

class _DqText {
  const _DqText._();
  static const pill = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w600,
    color: _DqColors.onSurface,
  );
  static const pillRed = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const dialogTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -.2,
    fontWeight: FontWeight.w700,
    color: _DqColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _DqColors.onSurfaceVariant,
  );
  static const evidenceTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const documentId = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    letterSpacing: .2,
    fontWeight: FontWeight.w700,
    color: _DqColors.onSurfaceVariant,
  );
  static const raceNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const riderName = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _DqColors.onSurface,
  );
  static const metricLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w600,
    color: _DqColors.onSurfaceVariant,
  );
  static const metricLabelDanger = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const metricValue = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w700,
    color: _DqColors.onSurface,
  );
  static const metricValueDanger = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const metricHintSafe = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _DqColors.tertiary,
  );
  static const metricHintDanger = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const deviation = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const scale = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _DqColors.onSurfaceVariant,
  );
  static const scaleSafe = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _DqColors.secondary,
  );
  static const scaleDanger = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const scrutBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const noteTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: _DqColors.onSurface,
  );
  static const required = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: _DqColors.primary,
  );
  static const actionButton = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
  );
  static const footer = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: .2,
    color: _DqColors.onSurfaceVariant,
  );
}

class _DqShadows {
  const _DqShadows._();
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const medium = BoxShadow(
    color: Color(0x14000000),
    blurRadius: 8,
    offset: Offset(0, 4),
  );
}
