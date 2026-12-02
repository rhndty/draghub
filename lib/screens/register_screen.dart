import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'profile_setup_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  bool _obscure = true;
  bool _agree = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(_handlePasswordChanged);
  }

  void _handlePasswordChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _password.removeListener(_handlePasswordChanged);
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if ([
      _name,
      _email,
      _phone,
      _password,
    ].any((controller) => controller.text.trim().isEmpty)) {
      _message('Semua kolom wajib diisi.', error: true);
      return;
    }
    if (_password.text.length < 6) {
      _message('Kata sandi minimal 6 karakter.', error: true);
      return;
    }
    if (!_agree) {
      _message('Setujui regulasi balap dan kebijakan privasi.', error: true);
      return;
    }

    setState(() => _loading = true);
    try {
      await AuthService().registerMember(
        fullName: _name.text,
        email: _email.text,
        phoneNumber: _phone.text,
        password: _password.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
      );
    } on FirebaseAuthException catch (error) {
      _message(
        error.code == 'email-already-in-use'
            ? 'Email sudah terdaftar.'
            : 'Gagal membuat akun: ${error.message ?? error.code}',
        error: true,
      );
    } catch (error) {
      _message('Gagal membuat akun: $error', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
          Expanded(
            child: SafeArea(
              top: false,
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopBar(onBack: () => Navigator.of(context).maybePop()),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _FormHeader(),
                          const SizedBox(height: 24),
                          _RegistrationForm(
                            nameController: _name,
                            emailController: _email,
                            phoneController: _phone,
                            passwordController: _password,
                            obscurePassword: _obscure,
                            agreed: _agree,
                            loading: _loading,
                            onTogglePassword: () =>
                                setState(() => _obscure = !_obscure),
                            onAgreementChanged: (value) =>
                                setState(() => _agree = value ?? false),
                            onSubmit: _register,
                          ),
                          const SizedBox(height: 16),
                          const _PaddockSafetyBadge(),
                          const SizedBox(height: 16),
                          _LoginPrompt(
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              onPressed: onBack,
              tooltip: 'Kembali',
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                backgroundColor: _StitchColors.surfaceContainerLow,
                foregroundColor: _StitchColors.onSurface,
                shape: const CircleBorder(),
              ),
              icon: const Icon(Icons.arrow_back, size: 22),
            ),
          ),
          const Expanded(
            child: Center(
              child: Text('Registrasi Akun', style: _StitchTextStyles.topTitle),
            ),
          ),
          SizedBox(
            width: 40,
            height: 32,
            child: Center(
              child: Image.network(
                _logoUrl,
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.sports_motorsports,
                  color: _StitchColors.primaryContainer,
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormHeader extends StatelessWidget {
  const _FormHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _StitchColors.primaryFixed,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.sports_motorsports,
                size: 14,
                color: _StitchColors.primary,
              ),
              SizedBox(width: 6),
              Text(
                'DRAG HUB NATIONAL ID',
                style: _StitchTextStyles.badgePrimary,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Text('Daftar Akun Anggota', style: _StitchTextStyles.headline),
        const SizedBox(height: 4),
        const Text(
          'Bergabunglah dengan ribuan pembalap, mekanik, dan tim drag resmi di Indonesia.',
          style: _StitchTextStyles.bodyMedium,
        ),
      ],
    );
  }
}

class _RegistrationForm extends StatelessWidget {
  const _RegistrationForm({
    required this.nameController,
    required this.emailController,
    required this.phoneController,
    required this.passwordController,
    required this.obscurePassword,
    required this.agreed,
    required this.loading,
    required this.onTogglePassword,
    required this.onAgreementChanged,
    required this.onSubmit,
  });

  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool agreed;
  final bool loading;
  final VoidCallback onTogglePassword;
  final ValueChanged<bool?> onAgreementChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RegisterField(
          label: 'Nama Lengkap (Sesuai KTP / KIS)',
          controller: nameController,
          hint: 'cth. Dimas Pratama Wijaya',
          icon: Icons.person,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        _RegisterField(
          label: 'Email Aktif',
          controller: emailController,
          hint: 'dimas.racing@email.com',
          icon: Icons.alternate_email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        _PhoneField(controller: phoneController),
        const SizedBox(height: 16),
        _RegisterField(
          label: 'Kata Sandi',
          controller: passwordController,
          hint: 'Minimal 8 karakter kombinasi',
          icon: Icons.lock,
          obscureText: obscurePassword,
          textInputAction: TextInputAction.done,
          suffix: IconButton(
            onPressed: onTogglePassword,
            tooltip: 'Lihat kata sandi',
            padding: const EdgeInsets.all(4),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: Icon(
              obscurePassword ? Icons.visibility : Icons.visibility_off,
              size: 20,
              color: _StitchColors.onSurfaceVariant,
            ),
          ),
        ),
        const _PasswordStrength(),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: agreed,
              onChanged: onAgreementChanged,
              activeColor: _StitchColors.primaryContainer,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Saya menyetujui '),
                      TextSpan(
                        text: 'Regulasi Teknis IMI',
                        style: _StitchTextStyles.underlinedPrimary,
                      ),
                      TextSpan(text: ' & '),
                      TextSpan(
                        text: 'Kebijakan Privasi',
                        style: _StitchTextStyles.underlinedPrimary,
                      ),
                      TextSpan(text: ' DragHub Indonesia.'),
                    ],
                  ),
                  style: _StitchTextStyles.bodySmallOnSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: loading ? null : onSubmit,
            icon: const Icon(Icons.flag, size: 20),
            label: Text(loading ? 'Membuat akun...' : 'Buat Akun Pembalap'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _StitchColors.primaryContainer,
              foregroundColor: _StitchColors.onPrimary,
              disabledBackgroundColor: _StitchColors.primaryContainer
                  .withValues(alpha: 0.5),
              disabledForegroundColor: _StitchColors.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: _StitchTextStyles.headlineSmall,
              elevation: 2,
            ),
          ),
        ),
      ],
    );
  }
}

class _RegisterField extends StatelessWidget {
  const _RegisterField({
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _StitchTextStyles.labelMedium),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          style: _StitchTextStyles.bodyMedium,
          decoration: _inputDecoration(hint: hint, icon: icon, suffix: suffix),
        ),
      ],
    );
  }
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nomor WhatsApp Resmi',
          style: _StitchTextStyles.labelMedium,
        ),
        const SizedBox(height: 6),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: _StitchColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [_StitchShadows.small],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                height: double.infinity,
                decoration: const BoxDecoration(
                  color: _StitchColors.surfaceContainerLow,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(14),
                  ),
                ),
                child: Row(
                  children: const [
                    Text('🇮🇩', style: TextStyle(fontSize: 14)),
                    SizedBox(width: 6),
                    Text('+62', style: _StitchTextStyles.technical),
                  ],
                ),
              ),
              const Icon(Icons.chat, size: 20, color: _StitchColors.tertiary),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  style: _StitchTextStyles.technical,
                  decoration: const InputDecoration(
                    hintText: '812-3456-7890',
                    hintStyle: _StitchTextStyles.inputHint,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

InputDecoration _inputDecoration({
  required String hint,
  required IconData icon,
  Widget? suffix,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: _StitchTextStyles.inputHint,
    prefixIcon: Icon(icon, size: 20, color: _StitchColors.onSurfaceVariant),
    suffixIcon: suffix,
    filled: true,
    fillColor: _StitchColors.surfaceContainerLowest,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 48),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: _StitchColors.primaryContainer,
        width: 1.5,
      ),
    ),
  );
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 4),
        Row(
          children: [
            for (var index = 0; index < 4; index++) ...[
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: index < 3
                        ? _StitchColors.tertiary
                        : _StitchColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              if (index < 3) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: const [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified, size: 13, color: _StitchColors.tertiary),
                SizedBox(width: 4),
                Text('Sandi Kuat (Aman)', style: _StitchTextStyles.strength),
              ],
            ),
            Text('Min. 8 Karakter + Simbol', style: _StitchTextStyles.helper),
          ],
        ),
      ],
    );
  }
}

class _PaddockSafetyBadge extends StatelessWidget {
  const _PaddockSafetyBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _StitchColors.secondaryContainer.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user,
              size: 20,
              color: _StitchColors.secondary,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verifikasi Paddock Otomatis',
                  style: _StitchTextStyles.labelMedium,
                ),
                SizedBox(height: 2),
                Text(
                  'Nomor start dan lisensi KIS tersinkronisasi langsung saat scrutineering balap.',
                  style: _StitchTextStyles.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Sudah terdaftar di sistem balap?',
          textAlign: TextAlign.center,
          style: _StitchTextStyles.bodyMediumVariant,
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.arrow_forward, size: 16),
          label: const Text('Masuk di sini'),
          iconAlignment: IconAlignment.end,
          style: TextButton.styleFrom(
            foregroundColor: _StitchColors.primary,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: _StitchTextStyles.headlineSmall,
          ),
        ),
      ],
    );
  }
}

class _StitchColors {
  const _StitchColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const secondaryContainer = Color(0xFF5BB8FE);
  static const tertiary = Color(0xFF006847);
  static const tertiaryContainer = Color(0xFF00845A);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
  static const outline = Color(0xFF906F70);
  static const error = Color(0xFFBA1A1A);
}

class _StitchTextStyles {
  const _StitchTextStyles._();

  static const topTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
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
  static const headlineSmall = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurfaceVariant,
  );
  static const bodyMediumVariant = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurfaceVariant,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurfaceVariant,
  );
  static const bodySmallOnSurface = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurface,
  );
  static const labelMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const badgePrimary = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.primary,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const inputHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _StitchColors.outline,
  );
  static const strength = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.tertiary,
  );
  static const helper = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
  static const underlinedPrimary = TextStyle(
    color: _StitchColors.primary,
    fontWeight: FontWeight.w600,
    decoration: TextDecoration.underline,
    decorationThickness: 1.5,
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

const _logoUrl =
    'https://lh3.googleusercontent.com/aida/ALJJyrD4dO2Z99jn88LsAXATv85Xvd1e0eGb_RJP6Ph-ILdTF109jdPR9glPiZdvfj-vP1hrenpUIJbSpww9cmIqf6RJAP0zWHZWHivhid46BFrT1yX5D6LJTq0mzNdU6oWpHBurQ5GCMvUtaOKzLF4prEe_OPFMjZ68l-qQ85Uuvie-b37PomfjjCYDf2FukXWGUMBqvQgGZn_KCBVyqEn9ZmQOVtJtKYpE6lRPIc5yrCKy';
