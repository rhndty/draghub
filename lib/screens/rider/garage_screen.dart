import 'package:flutter/material.dart';

import '../../models/motorcycle_model.dart';
import '../../services/motorcycle_service.dart';
import '../../theme/app_theme.dart';

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  final _service = MotorcycleService();

  Future<void> _openForm({MotorcycleModel? motorcycle}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _GarageColors.surface,
      builder: (_) =>
          _MotorcycleForm(service: _service, motorcycle: motorcycle),
    );
  }

  Future<void> _delete(MotorcycleModel motorcycle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus motor?'),
        content: Text(
          'Motor ${motorcycle.brand} ${motorcycle.modelName} akan dihapus dari garasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteMotorcycle(motorcycle.bikeId);
      if (mounted) _message('Motor berhasil dihapus.');
    } catch (error) {
      if (mounted) _message('Gagal menghapus motor: $error', error: true);
    }
  }

  void _message(String text, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? _GarageColors.error : _GarageColors.tertiary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _GarageColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _GarageHeader(),
            Expanded(
              child: StreamBuilder<List<MotorcycleModel>>(
                stream: _service.getMyMotorcyclesStream(),
                builder: (context, snapshot) {
                  final motorcycles =
                      snapshot.data ?? const <MotorcycleModel>[];
                  final legalCount = motorcycles.where(_isLikelyLegal).length;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      _GarageIntro(onAdd: () => _openForm()),
                      const SizedBox(height: 12),
                      _GarageSummary(
                        total: motorcycles.length,
                        legal: legalCount,
                      ),
                      const SizedBox(height: 16),
                      if (snapshot.hasError)
                        _GarageError(onRetry: () => setState(() {}))
                      else if (motorcycles.isEmpty)
                        _EmptyGarage(onAdd: () => _openForm())
                      else
                        ...motorcycles.map(
                          (motorcycle) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _MotorcycleCard(
                              motorcycle: motorcycle,
                              onEdit: () => _openForm(motorcycle: motorcycle),
                              onDelete: () => _delete(motorcycle),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      _MotorcycleFormAnchor(onAdd: () => _openForm()),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isLikelyLegal(MotorcycleModel motorcycle) {
    return motorcycle.pistonDiameterMm <= 63;
  }
}

class _GarageHeader extends StatelessWidget {
  const _GarageHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xE6FFFFFF),
        boxShadow: [_GarageShadows.header],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: _GarageColors.primaryContainer,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: const Icon(
              Icons.sports_motorsports,
              size: 20,
              color: _GarageColors.onPrimary,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('GARASI MOTOR SAYA', style: _GarageText.headerTitle),
          ),
          IconButton(
            onPressed: () {},
            tooltip: 'Pemberitahuan balapan',
            icon: const Icon(
              Icons.notifications,
              color: _GarageColors.onSurfaceVariant,
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _GarageColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              size: 18,
              color: _GarageColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _GarageIntro extends StatelessWidget {
  const _GarageIntro({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Garasi Motor Balap', style: _GarageText.pageTitle),
              SizedBox(height: 2),
              Text(
                'Kelola spesifikasi motor untuk regulasi scrutineering',
                style: _GarageText.bodySmall,
              ),
            ],
          ),
        ),
        ElevatedButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Tambah Motor'),
          style: ElevatedButton.styleFrom(
            backgroundColor: _GarageColors.primaryContainer,
            foregroundColor: _GarageColors.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: _GarageText.button,
          ),
        ),
      ],
    );
  }
}

class _GarageSummary extends StatelessWidget {
  const _GarageSummary({required this.total, required this.legal});

  final int total;
  final int legal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _GarageColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sports_score,
                size: 18,
                color: _GarageColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Total $total Kendaraan Terdaftar',
                style: _GarageText.summary,
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _GarageColors.tertiaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified,
                  size: 12,
                  color: _GarageColors.onTertiaryContainer,
                ),
                const SizedBox(width: 3),
                Text('$legal Lolos Scrut', style: _GarageText.legalBadge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MotorcycleCard extends StatelessWidget {
  const _MotorcycleCard({
    required this.motorcycle,
    required this.onEdit,
    required this.onDelete,
  });

  final MotorcycleModel motorcycle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final legal = motorcycle.pistonDiameterMm <= 63;
    final accent = legal ? _GarageColors.tertiary : _GarageColors.primary;
    return Container(
      decoration: BoxDecoration(
        color: _GarageColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_GarageShadows.card],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _BrandBadge(brand: motorcycle.brand),
                              _TypeBadge(type: motorcycle.vehicleType),
                              _StatusBadge(legal: legal),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          children: [
                            _IconAction(
                              icon: Icons.edit,
                              tooltip: 'Ubah motor',
                              onPressed: onEdit,
                            ),
                            const SizedBox(width: 4),
                            _IconAction(
                              icon: Icons.delete_outline,
                              tooltip: 'Hapus motor',
                              color: _GarageColors.primary,
                              onPressed: onDelete,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(motorcycle.modelName, style: _GarageText.motorName),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.pin_drop,
                          size: 14,
                          color: _GarageColors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'ID Motor: ${motorcycle.bikeId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _GarageText.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _TelemetrySpecs(motorcycle: motorcycle, legal: legal),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              legal ? Icons.verified_user : Icons.flag,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              legal
                                  ? '✓ Memenuhi regulasi piston'
                                  : 'Siap untuk kelas FFA / Bebas',
                              style: _GarageText.status.copyWith(color: accent),
                            ),
                          ],
                        ),
                        Text(
                          legal ? 'Braket Legal' : 'Overspec Kelas 63mm',
                          style: _GarageText.smallMuted,
                        ),
                      ],
                    ),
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

class _BrandBadge extends StatelessWidget {
  const _BrandBadge({required this.brand});

  final String brand;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _GarageColors.surfaceContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(brand.toUpperCase(), style: _GarageText.brandBadge),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});

  final VehicleType type;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: _GarageColors.primaryFixed,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        type == VehicleType.matic ? 'MATIC' : 'KOPLING',
        style: _GarageText.typeBadge,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.legal});

  final bool legal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: legal
            ? _GarageColors.tertiaryFixed
            : _GarageColors.errorContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            legal ? Icons.check_circle : Icons.warning,
            size: 12,
            color: legal
                ? _GarageColors.onTertiaryFixed
                : _GarageColors.onErrorContainer,
          ),
          const SizedBox(width: 3),
          Text(
            legal ? 'Legal' : 'Perlu Penyesuaian',
            style: legal ? _GarageText.legalBadge : _GarageText.errorBadge,
          ),
        ],
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          backgroundColor: _GarageColors.surfaceContainerLow,
          foregroundColor: color ?? _GarageColors.onSurface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        icon: Icon(icon, size: 18),
      ),
    );
  }
}

class _TelemetrySpecs extends StatelessWidget {
  const _TelemetrySpecs({required this.motorcycle, required this.legal});

  final MotorcycleModel motorcycle;
  final bool legal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _GarageColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Spec(
              label: 'Diameter Piston',
              value: '${motorcycle.pistonDiameterMm.toStringAsFixed(1)} mm',
              accent: !legal,
              badge: legal ? 'Legal s.d 63mm' : 'Overspec Kelas 63mm',
            ),
          ),
          Expanded(
            child: _Spec(
              label: 'Tipe Transmisi',
              value: motorcycle.vehicleType == VehicleType.matic
                  ? 'Matic'
                  : 'Kopling',
              detail: 'Regulasi teknis PRD',
            ),
          ),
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
    this.badge,
    this.accent = false,
  });

  final String label;
  final String value;
  final String? detail;
  final String? badge;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _GarageText.bodySmall),
        Text(
          value,
          style: accent ? _GarageText.technicalDanger : _GarageText.technical,
        ),
        if (badge != null)
          Container(
            margin: const EdgeInsets.only(top: 3),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: accent
                  ? _GarageColors.errorContainer
                  : _GarageColors.tertiaryFixedDim,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              badge!,
              style: accent ? _GarageText.errorBadge : _GarageText.legalBadge,
            ),
          ),
        if (detail != null) Text(detail!, style: _GarageText.bodySmall),
      ],
    );
  }
}

class _EmptyGarage extends StatelessWidget {
  const _EmptyGarage({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _GarageColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_GarageShadows.card],
      ),
      child: Column(
        children: [
          const Icon(
            Icons.two_wheeler,
            size: 48,
            color: _GarageColors.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          const Text('Garasi masih kosong', style: _GarageText.motorName),
          const SizedBox(height: 4),
          const Text(
            'Tambahkan motor untuk mendaftar event balap.',
            textAlign: TextAlign.center,
            style: _GarageText.bodySmall,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Motor'),
          ),
        ],
      ),
    );
  }
}

class _GarageError extends StatelessWidget {
  const _GarageError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          const Text(
            'Daftar motor gagal dimuat.',
            style: _GarageText.bodySmall,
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

class _MotorcycleFormAnchor extends StatelessWidget {
  const _MotorcycleFormAnchor({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return _FormCard(
      title: 'Form Tambah Motor Baru',
      subtitle: 'Spesifikasi Scrutineering IMI',
      onAdd: onAdd,
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.title,
    required this.subtitle,
    required this.onAdd,
  });

  final String title;
  final String subtitle;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _GarageColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [_GarageShadows.card],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.two_wheeler,
            size: 28,
            color: _GarageColors.primaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _GarageText.formTitle),
                Text(subtitle, style: _GarageText.bodySmall),
              ],
            ),
          ),
          TextButton(onPressed: onAdd, child: const Text('Buka Form')),
        ],
      ),
    );
  }
}

class _MotorcycleForm extends StatefulWidget {
  const _MotorcycleForm({required this.service, this.motorcycle});

  final MotorcycleService service;
  final MotorcycleModel? motorcycle;

  @override
  State<_MotorcycleForm> createState() => _MotorcycleFormState();
}

class _MotorcycleFormState extends State<_MotorcycleForm> {
  final _model = TextEditingController();
  final _piston = TextEditingController();
  String _brand = MotorcycleModel.supportedBrands.first;
  String _type = VehicleType.matic.value;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final motorcycle = widget.motorcycle;
    if (motorcycle != null) {
      _brand = motorcycle.brand;
      _type = motorcycle.vehicleType.value;
      _model.text = motorcycle.modelName;
      _piston.text = motorcycle.pistonDiameterMm.toString();
    }
  }

  @override
  void dispose() {
    _model.dispose();
    _piston.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final piston = double.tryParse(_piston.text.trim());
    if (_model.text.trim().isEmpty || piston == null || piston <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi semua field wajib dengan benar.'),
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      if (widget.motorcycle == null) {
        await widget.service.addMotorcycle(
          brand: _brand,
          modelName: _model.text,
          vehicleType: _type,
          pistonDiameterMm: piston,
        );
      } else {
        await widget.service.updateMotorcycle(
          bikeId: widget.motorcycle!.bikeId,
          brand: _brand,
          modelName: _model.text,
          vehicleType: _type,
          pistonDiameterMm: piston,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: _GarageColors.primaryContainer,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  child: const Icon(
                    Icons.two_wheeler,
                    size: 20,
                    color: _GarageColors.onPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.motorcycle == null
                            ? 'Form Tambah Motor Baru'
                            : 'Form Edit Motor',
                        style: _GarageText.formTitle,
                      ),
                      const Text(
                        'Spesifikasi Scrutineering IMI',
                        style: _GarageText.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Text('#RegulasiResmi', style: _GarageText.regulationTag),
              ],
            ),
            const SizedBox(height: 16),
            _FormLabel(label: 'Merk Motor'),
            DropdownButtonFormField<String>(
              initialValue: _brand,
              decoration: _fieldDecoration(),
              items: MotorcycleModel.supportedBrands
                  .map(
                    (brand) =>
                        DropdownMenuItem(value: brand, child: Text(brand)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _brand = value);
              },
            ),
            const SizedBox(height: 12),
            _FormLabel(label: 'Nama / Model Kendaraan'),
            TextField(
              controller: _model,
              decoration: _fieldDecoration(
                hintText: 'cth. Sonic 150R / Satria FU',
                suffixIcon: const Icon(Icons.sports_motorsports),
              ),
            ),
            const SizedBox(height: 12),
            _FormLabel(label: 'Tipe Transmisi'),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _GarageColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TypeChoice(
                      label: 'Matic',
                      icon: Icons.autorenew,
                      selected: _type == VehicleType.matic.value,
                      onTap: () =>
                          setState(() => _type = VehicleType.matic.value),
                    ),
                  ),
                  Expanded(
                    child: _TypeChoice(
                      label: 'Kopling (Manual)',
                      icon: Icons.sports_score,
                      selected: _type == VehicleType.kopling.value,
                      onTap: () =>
                          setState(() => _type = VehicleType.kopling.value),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _FormLabel(label: 'Diameter Piston Aktual (mm)'),
                const Text(
                  'Toleransi 0.05mm',
                  style: _GarageText.secondaryHint,
                ),
              ],
            ),
            TextField(
              controller: _piston,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _fieldDecoration(hintText: '63.5', suffix: 'mm'),
              style: _GarageText.technicalInput,
            ),
            const SizedBox(height: 4),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info, size: 16, color: _GarageColors.primary),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Wajib diukur dengan jangka sorong presisi sebelum scrutineering resmi.',
                    style: _GarageText.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _save,
                icon: const Icon(Icons.save, size: 20),
                label: Text(
                  _loading ? 'Menyimpan...' : 'Simpan ke Garasi Saya',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _GarageColors.primaryContainer,
                  foregroundColor: _GarageColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: _GarageText.button,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          text: label,
          children: const [
            TextSpan(
              text: ' *',
              style: TextStyle(color: _GarageColors.primary),
            ),
          ],
        ),
        style: _GarageText.label,
      ),
    );
  }
}

class _TypeChoice extends StatelessWidget {
  const _TypeChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? _GarageColors.surfaceContainerLowest
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: selected ? const [_GarageShadows.small] : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? _GarageColors.primary
                  : _GarageColors.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: _GarageText.label.copyWith(
                  color: selected
                      ? _GarageColors.primary
                      : _GarageColors.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration({
  String? hintText,
  Widget? suffixIcon,
  String? suffix,
}) {
  return InputDecoration(
    hintText: hintText,
    hintStyle: _GarageText.inputHint,
    suffixIcon: suffixIcon,
    suffixText: suffix,
    suffixStyle: _GarageText.suffix,
    filled: true,
    fillColor: _GarageColors.surfaceContainerLow,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(
        color: _GarageColors.primaryContainer,
        width: 1.5,
      ),
    ),
  );
}

class _GarageColors {
  const _GarageColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainer = Color(0xFFE7EEFF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const tertiaryContainer = Color(0xFF00845A);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const tertiaryFixedDim = Color(0xFF4EDEA3);
  static const error = Color(0xFFBA1A1A);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const onTertiaryContainer = Color(0xFFEEFFF3);
  static const onTertiaryFixed = Color(0xFF002113);
  static const onErrorContainer = Color(0xFF93000A);
}

class _GarageText {
  const _GarageText._();

  static const headerTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    letterSpacing: -0.16,
    fontWeight: FontWeight.w600,
    color: _GarageColors.onSurface,
  );
  static const pageTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: _GarageColors.onSurface,
  );
  static const motorName = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 24,
    height: 32 / 24,
    letterSpacing: -0.48,
    fontWeight: FontWeight.w700,
    color: _GarageColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _GarageColors.onSurfaceVariant,
  );
  static const summary = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _GarageColors.onSurface,
  );
  static const legalBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _GarageColors.onTertiaryFixed,
  );
  static const errorBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _GarageColors.onErrorContainer,
  );
  static const brandBadge = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _GarageColors.onSurface,
  );
  static const typeBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _GarageColors.primary,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w700,
    color: _GarageColors.onSurface,
  );
  static const technicalDanger = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w700,
    color: _GarageColors.primary,
  );
  static const status = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _GarageColors.onSurfaceVariant,
  );
  static const formTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _GarageColors.onSurface,
  );
  static const regulationTag = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _GarageColors.primary,
  );
  static const label = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
    color: _GarageColors.onSurface,
  );
  static const secondaryHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _GarageColors.secondary,
  );
  static const inputHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _GarageColors.onSurfaceVariant,
  );
  static const suffix = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _GarageColors.onSurfaceVariant,
  );
  static const technicalInput = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w700,
    color: _GarageColors.onSurface,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
  );
}

class _GarageShadows {
  const _GarageShadows._();

  static const header = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 8,
    offset: Offset(0, 1),
  );
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
}
