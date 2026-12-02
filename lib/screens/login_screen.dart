import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      _message('Email dan kata sandi wajib diisi.', error: true);
      return;
    }

    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      // AuthRoleGate observes authStateChanges and routes to the live portal.
    } on FirebaseAuthException catch (error) {
      _message(
        error.code == 'invalid-credential' || error.code == 'wrong-password'
            ? 'Email atau kata sandi tidak sesuai.'
            : 'Gagal masuk: ${error.message ?? error.code}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      _message(
        'Masukkan email terlebih dahulu untuk mengatur ulang sandi.',
        error: true,
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _message('Tautan pengaturan ulang sandi telah dikirim.');
    } on FirebaseAuthException catch (error) {
      _message(
        'Gagal mengirim tautan: ${error.message ?? error.code}',
        error: true,
      );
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _BrandHeader(),
                    const SizedBox(height: 4),
                    const _Headline(),
                    const SizedBox(height: 24),
                    _LoginForm(
                      emailController: _email,
                      passwordController: _password,
                      obscurePassword: _obscure,
                      rememberDevice: _remember,
                      loading: _loading,
                      onTogglePassword: () =>
                          setState(() => _obscure = !_obscure),
                      onRememberChanged: (value) =>
                          setState(() => _remember = value ?? false),
                      onForgotPassword: _resetPassword,
                      onSubmit: _login,
                    ),
                    const SizedBox(height: 16),
                    const _DividerLabel(),
                    const SizedBox(height: 16),
                    const _GoogleButton(),
                    const SizedBox(height: 16),
                    const _RegulationNotice(),
                    const SizedBox(height: 24),
                    _RegisterPrompt(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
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

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 56,
          width: double.infinity,
          child: Center(
            child: Image.network(
              _logoUrl,
              height: 40,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.sports_motorsports,
                color: _StitchColors.primaryContainer,
                size: 40,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: _StitchColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: _StitchColors.tertiary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'SISTEM SIRKUIT AKTIF • SERVER WAKTU 201M',
                style: _StitchTextStyles.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        Text(
          'Masuk ke Pitlane',
          textAlign: TextAlign.center,
          style: _StitchTextStyles.headline,
        ),
        SizedBox(height: 6),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'Kelola data balap, pantau live timing, dan verifikasi scrutineering kendaraanmu.',
            textAlign: TextAlign.center,
            style: _StitchTextStyles.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.rememberDevice,
    required this.loading,
    required this.onTogglePassword,
    required this.onRememberChanged,
    required this.onForgotPassword,
    required this.onSubmit,
  });

  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool rememberDevice;
  final bool loading;
  final VoidCallback onTogglePassword;
  final ValueChanged<bool?> onRememberChanged;
  final VoidCallback onForgotPassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_StitchShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LoginField(
            label: 'Email atau Nomor Lisensi Balap',
            trailingLabel: 'IMI / KIS VALID',
            controller: emailController,
            hint: 'contoh: pembalap@draghub.id atau KIS-2025-091',
            icon: Icons.badge,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          _LoginField(
            label: 'Kata Sandi',
            controller: passwordController,
            hint: 'Masukkan kata sandi',
            icon: Icons.lock,
            obscureText: obscurePassword,
            suffix: IconButton(
              onPressed: onTogglePassword,
              tooltip: 'Tampilkan sandi',
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: Icon(
                obscurePassword ? Icons.visibility : Icons.visibility_off,
                size: 20,
                color: _StitchColors.outline,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: rememberDevice,
                    onChanged: onRememberChanged,
                    activeColor: _StitchColors.primaryContainer,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const Text(
                    'Ingat di Perangkat Ini',
                    style: _StitchTextStyles.labelMedium,
                  ),
                ],
              ),
              TextButton(
                onPressed: onForgotPassword,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Lupa Kata Sandi?',
                  style: _StitchTextStyles.link,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: loading ? null : onSubmit,
              icon: const Icon(Icons.sports_score, size: 20),
              label: Text(loading ? 'Memproses...' : 'Masuk ke Pitlane'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _StitchColors.primaryContainer,
                foregroundColor: _StitchColors.onPrimary,
                disabledBackgroundColor: _StitchColors.primaryContainer
                    .withValues(alpha: 0.5),
                disabledForegroundColor: _StitchColors.onPrimary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: _StitchTextStyles.headlineSmall,
                elevation: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginField extends StatelessWidget {
  const _LoginField({
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    this.trailingLabel,
    this.obscureText = false,
    this.suffix,
    this.keyboardType,
  });

  final String label;
  final String? trailingLabel;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text(label, style: _StitchTextStyles.labelMedium)),
            if (trailingLabel != null)
              Text(trailingLabel!, style: _StitchTextStyles.validationLabel),
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          style: _StitchTextStyles.bodyMedium,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: _StitchTextStyles.inputHint,
            prefixIcon: Icon(icon, size: 20, color: _StitchColors.outline),
            suffixIcon: suffix,
            filled: true,
            fillColor: _StitchColors.surfaceContainerLow,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 44,
              minHeight: 48,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: _StitchColors.primaryContainer,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DividerLabel extends StatelessWidget {
  const _DividerLabel();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        const Divider(color: _StitchColors.surfaceContainerHighest, height: 1),
        Container(
          color: _StitchColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: const Text(
            'ATAU MASUK MELALUI',
            style: _StitchTextStyles.dividerLabel,
          ),
        ),
      ],
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: TextButton(
        onPressed: null,
        style: TextButton.styleFrom(
          backgroundColor: _StitchColors.surfaceContainerLow,
          disabledBackgroundColor: _StitchColors.surfaceContainerLow,
          disabledForegroundColor: _StitchColors.onSurface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 1,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            _GoogleMark(),
            SizedBox(width: 12),
            Text('Akun Google Pembalap', style: _StitchTextStyles.labelLarge),
          ],
        ),
      ),
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleMarkPainter()),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .36;
    final strokeWidth = size.shortestSide * .18;

    Paint segment(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final start = -math.pi / 4;
    final quarter = math.pi / 2;

    // The official Google mark is a four-colour "G". Drawing the arcs
    // directly avoids parsing SVG path commands with an incomplete parser.
    canvas.drawArc(
      rect,
      start,
      quarter * 1.12,
      false,
      segment(const Color(0xFF4285F4)),
    );
    canvas.drawArc(
      rect,
      start + quarter * 1.12,
      quarter * .92,
      false,
      segment(const Color(0xFF34A853)),
    );
    canvas.drawArc(
      rect,
      start + quarter * 2.04,
      quarter * .92,
      false,
      segment(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      rect,
      start + quarter * 2.96,
      quarter * 1.04,
      false,
      segment(const Color(0xFFEA4335)),
    );

    final blueBar = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(
      Offset(center.dx, center.dy),
      Offset(center.dx + radius + strokeWidth * .15, center.dy),
      blueBar,
    );
  }

  @override
  bool shouldRepaint(covariant _GoogleMarkPainter oldDelegate) => false;
}

class _RegulationNotice extends StatelessWidget {
  const _RegulationNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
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
            child: Text(
              'Akses paddock resmi diawasi regulasi Ikatan Motor Indonesia (IMI). Pastikan nomor kartu lisensi Anda masih aktif pada seri ini.',
              style: _StitchTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _RegisterPrompt extends StatelessWidget {
  const _RegisterPrompt({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Belum punya akun pembalap?',
            style: _StitchTextStyles.bodyMedium,
          ),
          const SizedBox(width: 4),
          TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Daftar Anggota',
              style: _StitchTextStyles.registerLink,
            ),
          ),
        ],
      ),
    );
  }
}

class _StitchColors {
  const _StitchColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const surfaceContainerHighest = Color(0xFFD8E3FB);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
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
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurfaceVariant,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurface,
  );
  static const labelSmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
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
  static const labelLarge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const validationLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.primary,
  );
  static const inputHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _StitchColors.outline,
  );
  static const link = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _StitchColors.primary,
  );
  static const dividerLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.outline,
  );
  static const registerLink = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _StitchColors.primary,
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
