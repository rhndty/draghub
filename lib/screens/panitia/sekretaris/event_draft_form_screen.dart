import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/event_model.dart';
import '../../../services/supabase_storage_service.dart';
import '../../../services/event_service.dart';
import '../../../theme/app_theme.dart';

class EventDraftFormScreen extends StatefulWidget {
  const EventDraftFormScreen({super.key, this.event});

  final EventModel? event;

  @override
  State<EventDraftFormScreen> createState() => _EventDraftFormScreenState();
}

class _EventDraftFormScreenState extends State<EventDraftFormScreen> {
  final _service = EventService();
  final _picker = ImagePicker();
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _fee = TextEditingController();
  final _quota = TextEditingController();
  final _piston = TextEditingController();
  final _bracket = TextEditingController();

  DateTime _date = DateTime.now().add(const Duration(days: 14));
  String _vehicle = 'MATIC';
  String? _imageUrl;
  Uint8List? _posterBytes;
  bool _uploading = false;
  bool _saving = false;

  bool get _isEditing => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    if (event != null) {
      _title.text = event.title;
      _location.text = event.location;
      _latitude.text = event.latitude?.toString() ?? '';
      _longitude.text = event.longitude?.toString() ?? '';
      _fee.text = event.registrationFee.toString();
      _quota.text = event.quota.toString();
      _piston.text = event.maxPistonDiameterMm.toString();
      _bracket.text = event.bracketSeconds.toString();
      _date = event.eventDate;
      _vehicle = event.vehicleType;
      _imageUrl = event.imageUrl.isEmpty ? null : event.imageUrl;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _fee.dispose();
    _quota.dispose();
    _piston.dispose();
    _bracket.dispose();
    super.dispose();
  }

  Future<void> _pickPoster() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        _message('Poster maksimal 5MB.', error: true);
        return;
      }
      if (!mounted) return;
      setState(() {
        _posterBytes = bytes;
        _imageUrl = null;
      });
    } catch (error) {
      _message('Poster gagal dipilih: $error', error: true);
    }
  }

  Future<String?> _uploadPoster() async {
    final bytes = _posterBytes;
    if (bytes == null) return _imageUrl;
    setState(() => _uploading = true);
    try {
      return await SupabaseStorageService.uploadBytes(
        bytes: bytes,
        folder: 'event_posters',
        fileName: 'poster_${DateTime.now().millisecondsSinceEpoch}',
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(DateTime.now()) ? DateTime.now() : _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _saveDraft() async {
    final piston = double.tryParse(_piston.text.trim().replaceAll(',', '.'));
    final bracket = double.tryParse(_bracket.text.trim().replaceAll(',', '.'));
    final fee = int.tryParse(_fee.text.trim().replaceAll('.', ''));
    final quota = int.tryParse(_quota.text.trim());
    final latitude = double.tryParse(
      _latitude.text.trim().replaceAll(',', '.'),
    );
    final longitude = double.tryParse(
      _longitude.text.trim().replaceAll(',', '.'),
    );
    if (_title.text.trim().isEmpty ||
        _location.text.trim().isEmpty ||
        piston == null ||
        bracket == null ||
        fee == null ||
        quota == null ||
        (_imageUrl == null && _posterBytes == null)) {
      _message(
        'Lengkapi seluruh field wajib dan unggah poster event.',
        error: true,
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final posterUrl = await _uploadPoster();
      if (posterUrl == null || posterUrl.isEmpty) {
        throw StateError('Poster event belum tersedia.');
      }

      if (_isEditing) {
        await _service.updateEventDraft(
          event: widget.event!,
          title: _title.text,
          location: _location.text,
          eventDate: _date,
          latitude: latitude,
          longitude: longitude,
          imageUrl: posterUrl,
          vehicleType: _vehicle,
          maxPistonDiameterMm: piston,
          bracketSeconds: bracket,
          registrationFee: fee,
          quota: quota,
        );
      } else {
        await _service.createEventDraft(
          title: _title.text,
          location: _location.text,
          eventDate: _date,
          latitude: latitude,
          longitude: longitude,
          imageUrl: posterUrl,
          vehicleType: _vehicle,
          maxPistonDiameterMm: piston,
          bracketSeconds: bracket,
          registrationFee: fee,
          quota: quota,
        );
      }
      if (!mounted) return;
      _message(
        _isEditing
            ? 'Draft event berhasil diperbarui.'
            : 'Draft event berhasil diajukan ke Ketua.',
      );
      Navigator.pop(context);
    } catch (error) {
      _message('Draft event gagal disimpan: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? _DraftColors.error : _DraftColors.tertiary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _DraftColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _DraftHeader(
              onBack: () => Navigator.of(context).maybePop(),
              editing: _isEditing,
            ),
            Expanded(
              child: Form(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _DraftStatusBar(editing: _isEditing),
                    const SizedBox(height: 12),
                    _TitleField(controller: _title),
                    const SizedBox(height: 12),
                    _PosterField(
                      posterBytes: _posterBytes,
                      imageUrl: _imageUrl,
                      uploading: _uploading,
                      onPick: _pickPoster,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _DateField(date: _date, onTap: _selectDate),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(child: _PaddockTimeField()),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _LocationField(controller: _location),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _CoordinateField(
                            controller: _latitude,
                            label: 'Latitude',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _CoordinateField(
                            controller: _longitude,
                            label: 'Longitude',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _FeeField(controller: _fee)),
                        const SizedBox(width: 10),
                        Expanded(child: _QuotaField(controller: _quota)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _RegulationCard(
                      vehicle: _vehicle,
                      pistonController: _piston,
                      bracketController: _bracket,
                      onVehicleChanged: (value) =>
                          setState(() => _vehicle = value),
                    ),
                    const SizedBox(height: 12),
                    const _AuthorizationInfo(),
                    const SizedBox(height: 16),
                    _SaveActions(
                      loading: _saving || _uploading,
                      editing: _isEditing,
                      onSubmit: _saveDraft,
                      onSaveLocal: () => _message('Draft tersimpan sementara.'),
                      onDiscard: _confirmDiscard,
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

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Buang draft?'),
        content: const Text('Perubahan pada formulir ini akan dibuang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut Edit'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buang Draft'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }
}

class _DraftHeader extends StatelessWidget {
  const _DraftHeader({required this.onBack, required this.editing});
  final VoidCallback onBack;
  final bool editing;
  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: const BoxDecoration(
      color: Color(0xE6FFFFFF),
      boxShadow: [_DraftShadows.small],
    ),
    child: Row(
      children: [
        IconButton(onPressed: onBack, icon: const Icon(Icons.arrow_back)),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    editing ? 'Edit Event' : 'Kelola Event',
                    style: _DraftText.headerTitle,
                  ),
                  const SizedBox(width: 6),
                  const _SecretaryBadge(),
                ],
              ),
              const Row(
                children: [
                  Icon(Icons.circle, size: 7, color: _DraftColors.tertiary),
                  SizedBox(width: 5),
                  Text('PADDOCK OPERATIONAL', style: _DraftText.operational),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(
            Icons.notifications,
            color: _DraftColors.onSurfaceVariant,
          ),
        ),
        const CircleAvatar(
          radius: 16,
          backgroundColor: _DraftColors.primary,
          child: Icon(Icons.person, size: 18, color: Colors.white),
        ),
      ],
    ),
  );
}

class _SecretaryBadge extends StatelessWidget {
  const _SecretaryBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: _DraftColors.primaryFixed,
      borderRadius: BorderRadius.circular(999),
    ),
    child: const Text('SEKRETARIS', style: _DraftText.secretary),
  );
}

class _DraftStatusBar extends StatelessWidget {
  const _DraftStatusBar({required this.editing});
  final bool editing;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Row(
        children: [
          const Icon(Icons.circle, size: 8, color: _DraftColors.tertiary),
          const SizedBox(width: 6),
          Text(
            editing
                ? 'EDIT DRAFT EVENT • SERI 2025'
                : 'DRAFT EVENT BARU • SERI 2025',
            style: _DraftText.smallOverline,
          ),
        ],
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: _DraftColors.surfaceContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          children: [
            Icon(Icons.cloud_done, size: 13, color: _DraftColors.tertiary),
            SizedBox(width: 4),
            Text('Tersimpan Lokal', style: _DraftText.localSaved),
          ],
        ),
      ),
    ],
  );
}

class _TitleField extends StatelessWidget {
  const _TitleField({required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => _FormCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Judul Event Balap *', style: _DraftText.labelTitle),
            Text('Seri Nasional', style: _DraftText.smallMuted),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: _decoration(
            hint: 'Masukkan nama resmi kejuaraan',
            icon: Icons.sports_score,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Gunakan format: [Nama Kejuaraan] • [Lokasi/Sirkuit]',
          style: _DraftText.helper,
        ),
      ],
    ),
  );
}

class _PosterField extends StatelessWidget {
  const _PosterField({
    required this.posterBytes,
    required this.imageUrl,
    required this.uploading,
    required this.onPick,
  });
  final Uint8List? posterBytes;
  final String? imageUrl;
  final bool uploading;
  final VoidCallback onPick;
  @override
  Widget build(BuildContext context) {
    final image = posterBytes != null
        ? Image.memory(posterBytes!, fit: BoxFit.cover)
        : imageUrl != null
        ? Image.network(
            imageUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const _PosterPlaceholder(),
          )
        : const _PosterPlaceholder();
    return _FormCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.art_track, color: _DraftColors.primaryContainer),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Poster Resmi Event',
                  style: _DraftText.sectionTitle,
                ),
              ),
              _RatioBadge(),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _DraftColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(width: 88, height: 112, child: image),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _DraftColors.tertiary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          uploading
                              ? 'Mengunggah poster...'
                              : imageUrl != null || posterBytes != null
                              ? 'Poster siap • Supabase Storage'
                              : 'Poster belum diunggah',
                          style: _DraftText.hosted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'JPG, PNG, WebP • Maks. 5MB',
                        style: _DraftText.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: uploading ? null : onPick,
                          icon: const Icon(Icons.swap_horiz),
                          label: Text(
                            imageUrl == null && posterBytes == null
                                ? 'Pilih Poster'
                                : 'Ganti Poster',
                          ),
                        ),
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

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();
  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: _DraftColors.surfaceContainerHigh,
    child: Center(
      child: Icon(Icons.image, size: 34, color: _DraftColors.onSurfaceVariant),
    ),
  );
}

class _RatioBadge extends StatelessWidget {
  const _RatioBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: _DraftColors.secondaryFixed,
      borderRadius: BorderRadius.circular(999),
    ),
    child: const Text('RASIO 4:5', style: _DraftText.ratio),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({required this.date, required this.onTap});
  final DateTime date;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => _FormCard(
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tanggal *', style: _DraftText.labelTitle),
          const SizedBox(height: 8),
          Row(
            children: const [
              Icon(
                Icons.calendar_today,
                size: 18,
                color: _DraftColors.secondary,
              ),
              SizedBox(width: 6),
              Text('Pilih tanggal event', style: _DraftText.input),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${date.day} ${_month(date.month)} ${date.year}',
            style: _DraftText.helper,
          ),
        ],
      ),
    ),
  );
}

class _PaddockTimeField extends StatelessWidget {
  const _PaddockTimeField();
  @override
  Widget build(BuildContext context) => const _FormCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Paddock Buka *', style: _DraftText.labelTitle),
        SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.schedule, size: 18, color: _DraftColors.secondary),
            SizedBox(width: 6),
            Text('13:00 WIB', style: _DraftText.input),
          ],
        ),
        SizedBox(height: 4),
        Text('Scrutineering on-site', style: _DraftText.helper),
      ],
    ),
  );
}

class _LocationField extends StatelessWidget {
  const _LocationField({required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => _FormCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text('Lokasi Sirkuit Balap *', style: _DraftText.labelTitle),
            _TrackBadge(),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          decoration: _decoration(
            hint: 'Pilih atau ketik sirkuit resmi IMI',
            icon: Icons.location_on,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _DraftColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 15,
                    color: _DraftColors.tertiary,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Homologasi IMI Jatim Terverifikasi',
                    style: _DraftText.helper,
                  ),
                ],
              ),
              Text('Drag Strip A', style: _DraftText.labelTitle),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CoordinateField extends StatelessWidget {
  const _CoordinateField({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(
      decimal: true,
      signed: true,
    ),
    decoration: InputDecoration(
      labelText: label,
      hintText: label == 'Latitude' ? '-7.25' : '112.75',
      prefixIcon: const Icon(Icons.my_location_outlined),
    ),
  );
}

class _TrackBadge extends StatelessWidget {
  const _TrackBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: _DraftColors.tertiaryContainer,
      borderRadius: BorderRadius.circular(5),
    ),
    child: const Text('LINTASAN 201M', style: _DraftText.trackBadge),
  );
}

class _FeeField extends StatelessWidget {
  const _FeeField({required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => _FormCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Biaya Daftar *', style: _DraftText.labelTitle),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: _decoration(hint: '150.000', prefix: 'Rp'),
        ),
        const SizedBox(height: 4),
        const Text('Per nomor start', style: _DraftText.helper),
      ],
    ),
  );
}

class _QuotaField extends StatelessWidget {
  const _QuotaField({required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => _FormCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Kuota Rider *', style: _DraftText.labelTitle),
            Icon(Icons.lock, size: 14, color: _DraftColors.onSurfaceVariant),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: _decoration(hint: '50', suffix: 'Slot'),
        ),
        const SizedBox(height: 4),
        const Text('Maks. 2 heat race', style: _DraftText.helper),
      ],
    ),
  );
}

class _RegulationCard extends StatelessWidget {
  const _RegulationCard({
    required this.vehicle,
    required this.pistonController,
    required this.bracketController,
    required this.onVehicleChanged,
  });
  final String vehicle;
  final TextEditingController pistonController;
  final TextEditingController bracketController;
  final ValueChanged<String> onVehicleChanged;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _DraftColors.surface,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [_DraftShadows.card],
    ),
    child: Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: Container(
            width: 5,
            decoration: const BoxDecoration(
              color: _DraftColors.primaryContainer,
              borderRadius: BorderRadius.horizontal(left: Radius.circular(5)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(
                    Icons.tune,
                    size: 20,
                    color: _DraftColors.primaryContainer,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'REGULASI TEKNIS WAJIB',
                    style: _DraftText.smallOverline,
                  ),
                ],
              ),
              const SizedBox(height: 3),
              const Text(
                'SPESIFIKASI KELAS RESMI (SINGLE CLASS)',
                style: _DraftText.sectionTitle,
              ),
              const Text(
                'Parameter baku scrutineering lintasan 201 meter',
                style: _DraftText.bodySmall,
              ),
              const SizedBox(height: 12),
              const Text('Tipe Kendaraan *', style: _DraftText.labelTitle),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: vehicle,
                decoration: _decoration(),
                items: const [
                  DropdownMenuItem(
                    value: 'MATIC',
                    child: Text('Matic (CVT Otomatis)'),
                  ),
                  DropdownMenuItem(
                    value: 'KOPLING',
                    child: Text('Kopling Manual (Underbone/Sport)'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) onVehicleChanged(value);
                },
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Batas Maksimal Piston *', style: _DraftText.labelTitle),
                  Text('Standar kelas 63mm', style: _DraftText.smallPrimary),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: pistonController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _decoration(hint: '63.0', suffix: 'mm'),
              ),
              const SizedBox(height: 4),
              const Text(
                'Batas toleransi maksimal kaliber buret scrutineer: +0.05 mm.',
                style: _DraftText.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('Braket Waktu Target *', style: _DraftText.labelTitle),
                  Text(
                    'Indeks waktu resmi IMI',
                    style: _DraftText.smallSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: bracketController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _decoration(hint: '7.0', suffix: 'Detik'),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pembalap yang menembus waktu di bawah braket akan terkena penalti BREAKOUT.',
                style: _DraftText.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AuthorizationInfo extends StatelessWidget {
  const _AuthorizationInfo();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _DraftColors.secondaryFixed.withValues(alpha: .65),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Icon(
          Icons.assignment_turned_in,
          size: 22,
          color: _DraftColors.secondary,
        ),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Alur Otorisasi Event', style: _DraftText.sectionTitle),
              Text(
                'Draft event ini akan diteruskan ke Meja Ketua Umum untuk otorisasi dan publikasi resmi ke aplikasi Rider.',
                style: _DraftText.bodySmall,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SaveActions extends StatelessWidget {
  const _SaveActions({
    required this.loading,
    required this.editing,
    required this.onSubmit,
    required this.onSaveLocal,
    required this.onDiscard,
  });
  final bool loading, editing;
  final VoidCallback onSubmit, onSaveLocal, onDiscard;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: loading ? null : onSubmit,
          icon: const Icon(Icons.send),
          label: Text(
            loading
                ? 'Mengunggah & Mengirim...'
                : editing
                ? 'Simpan Perubahan Draft'
                : 'Simpan Draft Event & Ajukan ke Ketua',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _DraftColors.primaryContainer,
            foregroundColor: Colors.white,
            textStyle: _DraftText.button,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextButton.icon(
            onPressed: onSaveLocal,
            icon: const Icon(Icons.save, size: 15),
            label: const Text('Simpan Sementara'),
          ),
          const Text(' • '),
          TextButton.icon(
            onPressed: onDiscard,
            icon: const Icon(Icons.delete, size: 15),
            label: const Text('Buang Draft'),
            style: TextButton.styleFrom(foregroundColor: _DraftColors.error),
          ),
        ],
      ),
    ],
  );
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: const BoxDecoration(
      color: _DraftColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_DraftShadows.small],
    ),
    child: child,
  );
}

InputDecoration _decoration({
  String? hint,
  IconData? icon,
  String? prefix,
  String? suffix,
}) => InputDecoration(
  hintText: hint,
  hintStyle: _DraftText.hint,
  prefixIcon: icon == null
      ? null
      : Icon(icon, color: _DraftColors.primaryContainer),
  prefixText: prefix == null ? null : '$prefix ',
  suffixText: suffix,
  filled: true,
  fillColor: _DraftColors.surfaceContainerLow,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide.none,
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide.none,
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: const BorderSide(
      color: _DraftColors.primaryContainer,
      width: 1.5,
    ),
  ),
);

String _month(int month) => const [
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
][month - 1];

class _DraftColors {
  const _DraftColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainer = Color(0xFFE7EEFF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const onSecondaryFixed = Color(0xFF001D31);
  static const tertiary = Color(0xFF006847);
  static const tertiaryContainer = Color(0xFF00845A);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const error = Color(0xFFBA1A1A);
}

class _DraftText {
  const _DraftText._();
  static const headerTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _DraftColors.onSurface,
  );
  static const secretary = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _DraftColors.primary,
  );
  static const operational = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    color: _DraftColors.onSurfaceVariant,
  );
  static const smallOverline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w600,
    color: _DraftColors.onSurfaceVariant,
  );
  static const localSaved = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _DraftColors.tertiary,
  );
  static const labelTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _DraftColors.onSurface,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    letterSpacing: .4,
    color: _DraftColors.onSurfaceVariant,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _DraftColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _DraftColors.onSurfaceVariant,
  );
  static const helper = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _DraftColors.onSurfaceVariant,
  );
  static const ratio = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: _DraftColors.onSecondaryFixed,
  );
  static const hosted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const trackBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const input = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    color: _DraftColors.onSurface,
  );
  static const hint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    color: _DraftColors.onSurfaceVariant,
  );
  static const smallPrimary = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _DraftColors.primary,
  );
  static const smallSecondary = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    color: _DraftColors.secondary,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
}

class _DraftShadows {
  const _DraftShadows._();
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  );
}
