import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/supabase_storage_service.dart';
import '../theme/app_theme.dart';
import 'auth_role_gate.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nickname = TextEditingController();
  final _startNumber = TextEditingController(text: '099');
  final _city = TextEditingController();

  String? _bloodType = 'B+';
  Uint8List? _photoBytes;
  String? _photoUrl;
  bool _loading = false;
  bool _uploading = false;

  static const _cities = <String>[
    'Surabaya, Jawa Timur',
    'DKI Jakarta',
    'Bandung, Jawa Barat',
    'Semarang, Jawa Tengah',
    'Makassar, Sulawesi Selatan',
  ];

  static const _bloodTypes = <String>[
    'A+',
    'B+',
    'AB+',
    'O+',
    'A-',
    'B-',
    'AB-',
    'O-',
  ];

  @override
  void dispose() {
    _nickname.dispose();
    _startNumber.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _selectPhoto() async {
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
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoUrl = null;
      });
    } catch (error) {
      _message('Foto profil gagal dipilih: $error', error: true);
    }
  }

  Future<void> _uploadProfilePhoto() async {
    if (_photoBytes == null) return;
    setState(() => _uploading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) throw StateError('Sesi akun tidak ditemukan.');
      _photoUrl = await SupabaseStorageService.uploadBytes(
        bytes: _photoBytes!,
        folder: 'profile_photos',
        fileName: 'profile_${uid}_${DateTime.now().millisecondsSinceEpoch}',
      );
    } catch (error) {
      _message('Foto profil gagal diunggah: $error', error: true);
      rethrow;
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _message('Sesi akun tidak ditemukan.', error: true);
      return;
    }
    if (_nickname.text.trim().isEmpty ||
        _startNumber.text.trim().isEmpty ||
        _city.text.trim().isEmpty ||
        _bloodType == null) {
      _message(
        'Lengkapi nama panggilan, nomor start, kota, dan golongan darah.',
        error: true,
      );
      return;
    }

    setState(() => _loading = true);
    try {
      if (_photoBytes != null && _photoUrl == null) {
        await _uploadProfilePhoto();
      }
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'nickname': _nickname.text.trim(),
        'teamName': _nickname.text.trim(),
        'favoriteStartNumber': _startNumber.text.trim(),
        'city': _city.text.trim(),
        'bloodType': _bloodType,
        if (_photoUrl != null) 'photoUrl': _photoUrl,
      }, SetOptions(merge: true));

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthRoleGate()),
        (_) => false,
      );
    } catch (error) {
      _message('Profil gagal disimpan: $error', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _skip() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthRoleGate()),
      (_) => false,
    );
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error
            ? _StitchColors.error
            : _StitchColors.tertiaryContainer,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _StitchColors.surface,
      body: Column(
        children: [
          const SafeArea(
            bottom: false,
            child: SizedBox(
              height: 28,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: _StatusBar(),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopNavigation(onSkip: _skip),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _PageHeader(),
                          const SizedBox(height: 16),
                          const _ProgressCard(),
                          const SizedBox(height: 24),
                          _AvatarUpload(
                            photoBytes: _photoBytes,
                            uploading: _uploading,
                            onPressed: _selectPhoto,
                          ),
                          const SizedBox(height: 24),
                          _ProfileForm(
                            nicknameController: _nickname,
                            startNumberController: _startNumber,
                            cityController: _city,
                            cities: _cities,
                            bloodType: _bloodType,
                            bloodTypes: _bloodTypes,
                            onCityChanged: (value) => setState(() {
                              _city.text = value ?? '';
                            }),
                            onBloodTypeChanged: (value) =>
                                setState(() => _bloodType = value),
                          ),
                          const SizedBox(height: 16),
                          const _MedicalNotice(),
                          const SizedBox(height: 24),
                          _SaveSection(
                            loading: _loading || _uploading,
                            onPressed: _save,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SafeArea(
            top: false,
            child: SizedBox(height: 20, child: Center(child: _HomeIndicator())),
          ),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('09:41', style: _StitchTextStyles.statusTime),
        Row(
          children: const [
            Icon(
              Icons.signal_cellular_4_bar,
              size: 16,
              color: _StitchColors.statusText,
            ),
            SizedBox(width: 4),
            Icon(Icons.wifi, size: 16, color: _StitchColors.statusText),
            SizedBox(width: 4),
            Icon(Icons.battery_full, size: 18, color: _StitchColors.statusText),
          ],
        ),
      ],
    );
  }
}

class _TopNavigation extends StatelessWidget {
  const _TopNavigation({required this.onSkip});

  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _StitchColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.sports_motorsports,
                  size: 20,
                  color: _StitchColors.primary,
                ),
              ),
              const SizedBox(width: 4),
              const Text('DragHub ID', style: _StitchTextStyles.topBrand),
            ],
          ),
          TextButton(
            onPressed: onSkip,
            style: TextButton.styleFrom(
              backgroundColor: _StitchColors.surfaceContainerLow,
              foregroundColor: _StitchColors.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              textStyle: _StitchTextStyles.labelMedium,
            ),
            child: const Text('Lewati Sementara'),
          ),
        ],
      ),
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pengaturan Profil Pembalap', style: _StitchTextStyles.headline),
        SizedBox(height: 4),
        Text(
          'Lengkapi identitas balapmu untuk mempermudah pendaftaran event dan scrutineering.',
          style: _StitchTextStyles.bodyMedium,
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_StitchShadows.small],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      color: _StitchColors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text('1', style: _StitchTextStyles.stepNumber),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Langkah 1/2: Identitas Balap',
                    style: _StitchTextStyles.labelLarge,
                  ),
                ],
              ),
              const Text('50% SELESAI', style: _StitchTextStyles.progressLabel),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: const LinearProgressIndicator(
              value: 0.5,
              minHeight: 6,
              color: _StitchColors.primaryContainer,
              backgroundColor: _StitchColors.surfaceContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarUpload extends StatelessWidget {
  const _AvatarUpload({
    required this.photoBytes,
    required this.uploading,
    required this.onPressed,
  });

  final Uint8List? photoBytes;
  final bool uploading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: _StitchColors.surfaceContainerLow,
                shape: BoxShape.circle,
                boxShadow: [_StitchShadows.small],
              ),
              child: photoBytes == null
                  ? const Icon(
                      Icons.sports_motorsports,
                      size: 48,
                      color: _StitchColors.outline,
                    )
                  : ClipOval(
                      child: Image.memory(photoBytes!, fit: BoxFit.cover),
                    ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  onPressed: uploading ? null : onPressed,
                  tooltip: 'Unggah foto profil',
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    backgroundColor: _StitchColors.primaryContainer,
                    foregroundColor: _StitchColors.onPrimary,
                    disabledBackgroundColor: _StitchColors.primaryContainer
                        .withValues(alpha: 0.5),
                    shape: const CircleBorder(),
                    elevation: 2,
                  ),
                  icon: uploading
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _StitchColors.onPrimary,
                          ),
                        )
                      : const Icon(Icons.photo_camera, size: 16),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Unggah Foto Profil / KIS',
          style: _StitchTextStyles.labelMedium,
        ),
        const SizedBox(height: 2),
        const Text(
          'Format JPG/PNG, ukuran maks. 5MB',
          style: _StitchTextStyles.bodySmall,
        ),
      ],
    );
  }
}

class _ProfileForm extends StatelessWidget {
  const _ProfileForm({
    required this.nicknameController,
    required this.startNumberController,
    required this.cityController,
    required this.cities,
    required this.bloodType,
    required this.bloodTypes,
    required this.onCityChanged,
    required this.onBloodTypeChanged,
  });

  final TextEditingController nicknameController;
  final TextEditingController startNumberController;
  final TextEditingController cityController;
  final List<String> cities;
  final String? bloodType;
  final List<String> bloodTypes;
  final ValueChanged<String?> onCityChanged;
  final ValueChanged<String?> onBloodTypeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RequiredField(
          label: 'Nama Panggilan / Nama Tim Balap',
          hint: "cth. Dimas 'The Flash' / Sumber Makmur RT",
          controller: nicknameController,
          icon: Icons.badge,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        _StartNumberField(controller: startNumberController),
        const SizedBox(height: 16),
        _CityDropdown(
          selectedCity: cityController.text.isEmpty
              ? null
              : cityController.text,
          cities: cities,
          onChanged: onCityChanged,
        ),
        const SizedBox(height: 16),
        _BloodTypeSelector(
          selectedBloodType: bloodType,
          bloodTypes: bloodTypes,
          onChanged: onBloodTypeChanged,
        ),
      ],
    );
  }
}

class _RequiredField extends StatelessWidget {
  const _RequiredField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.icon,
    this.textInputAction,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData icon;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RequiredLabel(label: label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          textInputAction: textInputAction,
          style: _StitchTextStyles.bodyMediumOnSurface,
          decoration: _fieldDecoration(hint: hint, icon: icon),
        ),
      ],
    );
  }
}

class _StartNumberField extends StatelessWidget {
  const _StartNumberField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _RequiredLabel(label: 'Nomor Start Favorit'),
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
                  Text(
                    'Tersedia di Kelas Bracket',
                    style: _StitchTextStyles.tertiaryBadge,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _StitchColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [_StitchShadows.small],
          ),
          child: Row(
            children: [
              const Icon(Icons.tag, size: 20, color: _StitchColors.primary),
              const SizedBox(width: 8),
              const Text('DRAG-', style: _StitchTextStyles.technicalMuted),
              SizedBox(
                width: 80,
                child: TextField(
                  controller: controller,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  style: _StitchTextStyles.startNumber,
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: '000',
                    hintStyle: _StitchTextStyles.startNumberHint,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.only(left: 4),
                  ),
                ),
              ),
              const Spacer(),
              const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Format Digital', style: _StitchTextStyles.bodySmall),
                  Text(
                    '3 DIGIT NASIONAL',
                    style: _StitchTextStyles.formatLabel,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CityDropdown extends StatelessWidget {
  const _CityDropdown({
    required this.selectedCity,
    required this.cities,
    required this.onChanged,
  });

  final String? selectedCity;
  final List<String> cities;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _RequiredLabel(label: 'Kota Domisili Pembalap'),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: selectedCity,
          onChanged: onChanged,
          icon: const Icon(
            Icons.expand_more,
            size: 20,
            color: _StitchColors.onSurfaceVariant,
          ),
          style: _StitchTextStyles.bodyMediumOnSurface,
          decoration: _fieldDecoration(
            hint: 'Pilih Kota / Kabupaten (cth. Surabaya, Jawa Timur)',
            icon: Icons.location_on,
          ),
          items: cities
              .map(
                (city) =>
                    DropdownMenuItem<String>(value: city, child: Text(city)),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _BloodTypeSelector extends StatelessWidget {
  const _BloodTypeSelector({
    required this.selectedBloodType,
    required this.bloodTypes,
    required this.onChanged,
  });

  final String? selectedBloodType;
  final List<String> bloodTypes;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: const [
                Icon(Icons.emergency, size: 16, color: _StitchColors.primary),
                SizedBox(width: 6),
                _RequiredLabel(label: 'Golongan Darah (Tim Medis Sirkuit)'),
              ],
            ),
            const Text('Standar Medis IMI', style: _StitchTextStyles.helper),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: bloodTypes.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 2.9,
          ),
          itemBuilder: (context, index) {
            final type = bloodTypes[index];
            final selected = selectedBloodType == type;
            return InkWell(
              onTap: () => onChanged(type),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? _StitchColors.primaryContainer
                      : _StitchColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [_StitchShadows.small],
                ),
                child: Text(
                  type,
                  style: _StitchTextStyles.technical.copyWith(
                    color: selected
                        ? _StitchColors.onPrimary
                        : _StitchColors.onSurface,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _RequiredLabel extends StatelessWidget {
  const _RequiredLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: _StitchTextStyles.labelMedium),
        const SizedBox(width: 6),
        const Text('*', style: _StitchTextStyles.required),
      ],
    );
  }
}

class _MedicalNotice extends StatelessWidget {
  const _MedicalNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _StitchColors.primaryFixed,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.verified_user,
              size: 18,
              color: _StitchColors.primary,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Data golongan darah dan kontak darurat akan dicetak otomatis pada ',
                  ),
                  TextSpan(
                    text: 'Kartu Paddock & Gelang Scrutineering',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: ' resmi.'),
                ],
              ),
              style: _StitchTextStyles.medicalText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveSection extends StatelessWidget {
  const _SaveSection({required this.loading, required this.onPressed});

  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 52,
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: loading ? null : onPressed,
            icon: const Icon(Icons.arrow_forward, size: 20),
            label: Text(
              loading ? 'Menyimpan...' : 'Simpan Profil & Lanjut ke Pitlane',
            ),
            iconAlignment: IconAlignment.end,
            style: ElevatedButton.styleFrom(
              backgroundColor: _StitchColors.primaryContainer,
              foregroundColor: _StitchColors.onPrimary,
              disabledBackgroundColor: _StitchColors.primaryContainer
                  .withValues(alpha: 0.5),
              disabledForegroundColor: _StitchColors.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: _StitchTextStyles.labelLarge,
              elevation: 2,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.lock, size: 14, color: _StitchColors.onSurfaceVariant),
            SizedBox(width: 6),
            Text(
              'Enkripsi sertifikasi resmi DragHub Indonesia',
              style: _StitchTextStyles.helper,
            ),
          ],
        ),
      ],
    );
  }
}

InputDecoration _fieldDecoration({
  required String hint,
  required IconData icon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: _StitchTextStyles.inputHint,
    prefixIcon: Icon(icon, size: 20, color: _StitchColors.onSurfaceVariant),
    filled: true,
    fillColor: _StitchColors.surfaceContainerLowest,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 48),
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
        color: _StitchColors.primaryContainer,
        width: 1.5,
      ),
    ),
  );
}

class _HomeIndicator extends StatelessWidget {
  const _HomeIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 128,
      height: 4,
      decoration: BoxDecoration(
        color: _StitchColors.statusText.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class _StitchColors {
  const _StitchColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainer = Color(0xFFE7EEFF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const tertiaryContainer = Color(0xFF00845A);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const onTertiaryFixed = Color(0xFF002113);
  static const outline = Color(0xFF906F70);
  static const error = Color(0xFFBA1A1A);
  static const statusText = Color(0xFF1E293B);
}

class _StitchTextStyles {
  const _StitchTextStyles._();

  static const statusTime = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.statusText,
  );
  static const topBrand = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    letterSpacing: -0.32,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const headline = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 24,
    height: 32 / 24,
    letterSpacing: -0.48,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurfaceVariant,
  );
  static const bodyMediumOnSurface = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurfaceVariant,
  );
  static const labelMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const labelLarge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w700,
  );
  static const progressLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const stepNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onPrimary,
  );
  static const inputHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _StitchColors.onSurfaceVariant,
  );
  static const required = TextStyle(fontSize: 14, color: _StitchColors.primary);
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const technicalMuted = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurfaceVariant,
  );
  static const startNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 32,
    height: 36 / 32,
    letterSpacing: -0.64,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primaryContainer,
  );
  static const startNumberHint = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 32,
    height: 36 / 32,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primaryContainer,
  );
  static const tertiaryBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onTertiaryFixed,
  );
  static const formatLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const helper = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
  static const medicalText = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurface,
  );
}

class _StitchShadows {
  const _StitchShadows._();

  static const small = BoxShadow(
    color: Color(0x14000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
}
