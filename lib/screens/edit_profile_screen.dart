import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/supabase_storage_service.dart';
import '../theme/app_theme.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final String? _uid = FirebaseAuth.instance.currentUser?.uid;
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _team = TextEditingController();
  final _city = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _uploading = false;
  String _email = '';
  String _startNumber = '—';
  String _bloodType = 'B+';
  String? _photoUrl;
  Uint8List? _photoBytes;

  static const _bloodTypes = ['A+', 'B+', 'AB+', 'O+', 'A-', 'B-', 'AB-', 'O-'];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _team.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (_uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .get();
      final data = doc.data() ?? <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _fullName.text = (data['fullName'] ?? '').toString();
        _phone.text = (data['phoneNumber'] ?? '').toString();
        _team.text = (data['teamName'] ?? data['nickname'] ?? '').toString();
        _city.text = (data['city'] ?? '').toString();
        _email =
            (data['email'] ?? FirebaseAuth.instance.currentUser?.email ?? '')
                .toString();
        _startNumber = (data['favoriteStartNumber'] ?? '—').toString();
        _bloodType = _bloodTypes.contains(data['bloodType'])
            ? data['bloodType'] as String
            : 'B+';
        _photoUrl = (data['photoUrl'] ?? data['profileImageUrl'])?.toString();
      });
    } catch (error) {
      _message('Gagal memuat data profil: $error', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        _message('Ukuran foto maksimal 5MB.', error: true);
        return;
      }
      if (mounted) {
        setState(() {
          _photoBytes = bytes;
          _photoUrl = null;
        });
      }
    } catch (error) {
      _message('Foto profil gagal dipilih: $error', error: true);
    }
  }

  Future<String?> _uploadPhoto() async {
    if (_photoBytes == null || _uid == null) return _photoUrl;
    setState(() => _uploading = true);
    try {
      return await SupabaseStorageService.uploadBytes(
        bytes: _photoBytes!,
        folder: 'profile_photos',
        fileName: 'profile_${_uid}_${DateTime.now().millisecondsSinceEpoch}',
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (_uid == null) {
      _message('Sesi akun tidak ditemukan.', error: true);
      return;
    }
    if (_fullName.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      _message('Nama lengkap dan nomor WhatsApp wajib diisi.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final photoUrl = await _uploadPhoto();
      await FirebaseFirestore.instance.collection('users').doc(_uid).update({
        'fullName': _fullName.text.trim(),
        'phoneNumber': _phone.text.trim(),
        'teamName': _team.text.trim(),
        'nickname': _team.text.trim(),
        'city': _city.text.trim(),
        'bloodType': _bloodType,
        ...?photoUrl == null ? null : {'photoUrl': photoUrl},
      });
      if (!mounted) return;
      _message('Profil pembalap berhasil diperbarui.');
      Navigator.pop(context);
    } catch (error) {
      _message('Profil gagal disimpan: $error', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error
            ? const Color(0xFFBA1A1A)
            : const Color(0xFF006847),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _EditColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _EditHeader(onBack: () => Navigator.of(context).maybePop()),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      children: [
                        _SubPageHeader(startNumber: _startNumber),
                        const SizedBox(height: 12),
                        _ProfilePhotoCard(
                          fullName: _fullName.text,
                          team: _team.text,
                          startNumber: _startNumber,
                          photoUrl: _photoUrl,
                          photoBytes: _photoBytes,
                          uploading: _uploading,
                          onPick: _pickPhoto,
                        ),
                        const SizedBox(height: 12),
                        _SectionCard(
                          icon: Icons.sports_motorsports_outlined,
                          title: 'Data Pribadi & Identitas Balap',
                          subtitle: 'Informasi resmi pada heat table dan scrutineering',
                          children: [
                            _Field(
                              label: 'NAMA LENGKAP (SESUAI KTP/KIS)',
                              controller: _fullName,
                              icon: Icons.person_outline,
                              requiredField: true,
                            ),
                            _Field(
                              label: 'NOMOR WHATSAPP / HP RESMI PADDOCK',
                              controller: _phone,
                              icon: Icons.chat_outlined,
                              keyboardType: TextInputType.phone,
                              requiredField: true,
                            ),
                            _Field(
                              label: 'NAMA TIM BALAP / RACING TEAM',
                              controller: _team,
                              icon: Icons.groups_outlined,
                            ),
                            _Field(
                              label: 'KOTA ASAL / PENGCAB IMI',
                              controller: _city,
                              icon: Icons.location_on_outlined,
                            ),
                            _ReadOnlyField(
                              label: 'NOMOR BALAP PERMANEN',
                              value: _startNumber,
                              icon: Icons.lock_outline,
                              badge: 'TERKUNCI',
                            ),
                            _ReadOnlyField(
                              label: 'ALAMAT EMAIL AKUN',
                              value: _email,
                              icon: Icons.alternate_email,
                              badge: 'TERVERIFIKASI',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _SectionCard(
                          icon: Icons.medical_services_outlined,
                          title: 'Lisensi & Keselamatan Medis',
                          subtitle:
                              'Data darurat yang membantu petugas paddock',
                          badge: 'PRIORITAS',
                          children: [
                            const Text(
                              'GOLONGAN DARAH',
                              style: _EditText.fieldLabel,
                            ),
                            const SizedBox(height: 7),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _bloodTypes.map((blood) {
                                final selected = blood == _bloodType;
                                return ChoiceChip(
                                  label: Text(blood),
                                  selected: selected,
                                  onSelected: (_) =>
                                      setState(() => _bloodType = blood),
                                  selectedColor: _EditColors.primaryContainer,
                                  labelStyle: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : _EditColors.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'Data ini digunakan untuk protokol medis paddock.',
                              style: _EditText.helper,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _saving || _uploading ? null : _save,
                          icon: (_saving || _uploading)
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _uploading
                                ? 'Mengunggah foto...'
                                : _saving
                                ? 'Menyimpan...'
                                : 'Simpan Perubahan Profil',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _EditColors.primaryContainer,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: _EditText.button,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            'Tersinkronisasi ke DragHub Race Control',
                            style: _EditText.helper,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditHeader extends StatelessWidget {
  const _EditHeader({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Container(
    height: 62,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: const BoxDecoration(
      color: _EditColors.surface,
      boxShadow: [_EditShadows.header],
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: _EditColors.primaryContainer,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Icon(
            Icons.sports_motorsports,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 9),
        const Expanded(child: Text('Profil Pembalap', style: _EditText.header)),
        IconButton(
          onPressed: onBack,
          tooltip: 'Kembali',
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );
}

class _SubPageHeader extends StatelessWidget {
  const _SubPageHeader({required this.startNumber});
  final String startNumber;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.filledTonal(
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Edit Profil Pembalap', style: _EditText.title),
            Text('DragHub Rider ID • #$startNumber', style: _EditText.overline),
          ],
        ),
      ),
      const _VerifiedBadge(),
    ],
  );
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: _EditColors.greenLight,
      borderRadius: BorderRadius.circular(999),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified, size: 14, color: _EditColors.tertiary),
        SizedBox(width: 4),
        Text('TERVERIFIKASI', style: _EditText.badgeGreen),
      ],
    ),
  );
}

class _ProfilePhotoCard extends StatelessWidget {
  const _ProfilePhotoCard({
    required this.fullName,
    required this.team,
    required this.startNumber,
    required this.photoUrl,
    required this.photoBytes,
    required this.uploading,
    required this.onPick,
  });
  final String fullName, team, startNumber;
  final String? photoUrl;
  final Uint8List? photoBytes;
  final bool uploading;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) => _EditPanel(
    child: Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: _EditColors.surfaceHigh,
              backgroundImage: photoBytes != null
                  ? MemoryImage(photoBytes!)
                  : photoUrl != null && photoUrl!.isNotEmpty
                  ? NetworkImage(photoUrl!)
                  : null,
              child:
                  photoBytes == null && (photoUrl == null || photoUrl!.isEmpty)
                  ? const Icon(
                      Icons.person,
                      size: 48,
                      color: _EditColors.primary,
                    )
                  : null,
            ),
            Positioned(
              right: -1,
              bottom: 0,
              child: IconButton.filled(
                onPressed: uploading ? null : onPick,
                icon: uploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.photo_camera_outlined, size: 17),
                style: IconButton.styleFrom(
                  backgroundColor: _EditColors.primaryContainer,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          fullName.isEmpty ? 'Pembalap DragHub' : fullName,
          style: _EditText.cardTitle,
        ),
        const SizedBox(height: 2),
        Text(
          '#$startNumber • ${team.isEmpty ? 'RIDER DRAGHUB' : team}',
          style: _EditText.technicalPrimary,
        ),
        const SizedBox(height: 8),
        const Text(
          'JPG/PNG maksimal 5MB. Foto digunakan pada profil dan tiket.',
          style: _EditText.helper,
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
    this.badge,
  });
  final IconData icon;
  final String title, subtitle;
  final List<Widget> children;
  final String? badge;
  @override
  Widget build(BuildContext context) => _EditPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: _EditColors.primaryFixed,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 17, color: _EditColors.primary),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _EditText.section),
                  Text(subtitle, style: _EditText.helper),
                ],
              ),
            ),
            if (badge != null) Text(badge!, style: _EditText.badgeRed),
          ],
        ),
        const SizedBox(height: 15),
        ..._withSpacing(children),
      ],
    ),
  );

  List<Widget> _withSpacing(List<Widget> items) => [
    for (var i = 0; i < items.length; i++) ...[
      if (i > 0) const SizedBox(height: 13),
      items[i],
    ],
  ];
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.icon,
    this.keyboardType,
    this.requiredField = false,
  });
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool requiredField;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label${requiredField ? ' *' : ''}', style: _EditText.fieldLabel),
      const SizedBox(height: 5),
      TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: _EditText.input,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, size: 18),
          filled: true,
          fillColor: _EditColors.canvas,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 13,
          ),
        ),
      ),
    ],
  );
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    required this.icon,
    required this.badge,
  });
  final String label, value, badge;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: Text(label, style: _EditText.fieldLabel)),
          Text(badge, style: _EditText.badgeGreen),
        ],
      ),
      const SizedBox(height: 5),
      TextField(
        enabled: false,
        controller: TextEditingController(text: value),
        style: _EditText.inputMuted,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, size: 18),
          filled: true,
          fillColor: _EditColors.surfaceHigh,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 13,
          ),
        ),
      ),
    ],
  );
}

class _EditPanel extends StatelessWidget {
  const _EditPanel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: _EditColors.white,
      borderRadius: BorderRadius.circular(14),
      boxShadow: const [_EditShadows.soft],
    ),
    child: child,
  );
}

class _EditColors {
  const _EditColors._();
  static const surface = Color(0xFFF9F9FF);
  static const white = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFF0F3FF);
  static const surfaceHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const tertiary = Color(0xFF006847);
  static const greenLight = Color(0xFFE9FBEF);
  static const onSurface = Color(0xFF111C2D);
  static const muted = Color(0xFF5C3F40);
}

class _EditText {
  const _EditText._();
  static const header = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _EditColors.onSurface,
  );
  static const title = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: _EditColors.onSurface,
  );
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _EditColors.muted,
  );
  static const section = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: _EditColors.onSurface,
  );
  static const cardTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _EditColors.onSurface,
  );
  static const technicalPrimary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: _EditColors.primaryContainer,
  );
  static const fieldLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: .2,
    color: _EditColors.onSurface,
  );
  static const input = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: _EditColors.onSurface,
  );
  static const inputMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: _EditColors.muted,
  );
  static const helper = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 1.35,
    color: _EditColors.muted,
  );
  static const badgeGreen = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _EditColors.tertiary,
  );
  static const badgeRed = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    fontWeight: FontWeight.w700,
    color: _EditColors.primary,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );
}

class _EditShadows {
  const _EditShadows._();
  static const soft = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  );
  static const header = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 8,
    offset: Offset(0, 1),
  );
}
