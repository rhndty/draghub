import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});

  final Widget next;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _checkpoints = <({double progress, String status})>[
    (progress: 0.35, status: 'Memuat sistem pitlane & data telemetri...'),
    (progress: 0.68, status: 'Kalibrasi sensor gerbang start 60ft...'),
    (progress: 0.92, status: 'Sinkronisasi timekeeper sirkuit...'),
    (progress: 1, status: 'Sistem siap di lintasan balap.'),
  ];

  Timer? _timer;
  late final AnimationController _syncController;
  double _progress = _checkpoints.first.progress;
  String _status = _checkpoints.first.status;
  int _checkpointIndex = 0;

  @override
  void initState() {
    super.initState();
    _syncController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _timer = Timer.periodic(const Duration(milliseconds: 700), (timer) {
      if (!mounted) return;

      _checkpointIndex++;
      if (_checkpointIndex < _checkpoints.length) {
        final checkpoint = _checkpoints[_checkpointIndex];
        setState(() {
          _progress = checkpoint.progress;
          _status = checkpoint.status;
        });
        return;
      }

      timer.cancel();
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: (_) => widget.next));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _syncController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: _StitchColors.surface,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: _StitchColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _StitchColors.surface,
        body: Column(
          children: [
            Expanded(
              child: _SplashCanvas(
                progress: _progress,
                status: _status,
                syncController: _syncController,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashCanvas extends StatelessWidget {
  const _SplashCanvas({
    required this.progress,
    required this.status,
    required this.syncController,
  });

  final double progress;
  final String status;
  final Animation<double> syncController;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _StitchColors.surfaceContainerLowest,
      child: Stack(
        children: [
          const Positioned(top: -48, right: -48, child: _TopRightGeometry()),
          const Positioned(
            bottom: -64,
            left: -64,
            child: _BottomLeftGeometry(),
          ),
          SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: SizedBox(
              height: 780,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _TopStage(),
                    _CenterStage(),
                    _BottomStage(
                      progress: progress,
                      status: status,
                      syncController: syncController,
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

class _TopStage extends StatelessWidget {
  const _TopStage();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _StitchColors.surfaceContainer,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [_StitchShadows.small],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: _StitchColors.tertiaryContainer,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              const Text(
                'PITLANE CONTROL',
                style: _StitchTextStyles.labelSmall,
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(
              Icons.sports_score,
              size: 16,
              color: _StitchColors.onSurfaceVariant,
            ),
            SizedBox(width: 4),
            Text('201M / 402M', style: _StitchTextStyles.labelSmallTechnical),
          ],
        ),
      ],
    );
  }
}

class _CenterStage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: 128,
                height: 128,
                decoration: const BoxDecoration(
                  color: _StitchColors.primaryFixed,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _StitchColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [_StitchShadows.medium],
              ),
              child: Image.network(
                _logoUrl,
                width: 192,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  width: 192,
                  height: 72,
                  child: Center(
                    child: Icon(
                      Icons.sports_motorsports,
                      size: 64,
                      color: _StitchColors.primaryContainer,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'DRAG'),
              TextSpan(
                text: 'HUB',
                style: TextStyle(color: _StitchColors.primaryContainer),
              ),
            ],
          ),
          style: _StitchTextStyles.wordmark,
        ),
        const SizedBox(height: 4),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'SISTEM MANAJEMEN BALAP DRAG RESMI',
            textAlign: TextAlign.center,
            style: _StitchTextStyles.labelMedium,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: _StitchColors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [_StitchShadows.small],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.verified,
                size: 14,
                color: _StitchColors.primaryContainer,
              ),
              SizedBox(width: 4),
              Text(
                'DRAGHUB OFFICIAL PITLANE • V2.4',
                style: _StitchTextStyles.badge,
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        const _TelemetryPreview(),
      ],
    );
  }
}

class _TelemetryPreview extends StatelessWidget {
  const _TelemetryPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: const [
          Expanded(
            child: _TelemetryCell(
              label: 'SENSOR RT',
              value: '0.001s',
              labelColor: _StitchColors.onSurfaceVariant,
              valueColor: _StitchColors.onSurface,
            ),
          ),
          Expanded(
            child: _TelemetryCell(
              label: 'GERBANG',
              value: 'READY',
              active: true,
              labelColor: _StitchColors.primaryContainer,
              valueColor: _StitchColors.primaryContainer,
            ),
          ),
          Expanded(
            child: _TelemetryCell(
              label: 'AKURASI',
              value: '100% ET',
              labelColor: _StitchColors.onSurfaceVariant,
              valueColor: _StitchColors.tertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _TelemetryCell extends StatelessWidget {
  const _TelemetryCell({
    required this.label,
    required this.value,
    required this.labelColor,
    required this.valueColor,
    this.active = false,
  });

  final String label;
  final String value;
  final Color labelColor;
  final Color valueColor;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: active
          ? BoxDecoration(
              color: _StitchColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(4),
              boxShadow: const [_StitchShadows.small],
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: _StitchTextStyles.labelSmall.copyWith(color: labelColor),
          ),
          Text(
            value,
            style: _StitchTextStyles.technical.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}

class _BottomStage extends StatelessWidget {
  const _BottomStage({
    required this.progress,
    required this.status,
    required this.syncController,
  });

  final double progress;
  final String status;
  final Animation<double> syncController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 240,
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Stack(
                  children: [
                    Container(height: 6, color: _StitchColors.surfaceContainer),
                    FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(
                        height: 6,
                        decoration: const BoxDecoration(
                          color: _StitchColors.primaryContainer,
                          borderRadius: BorderRadius.all(Radius.circular(999)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RotationTransition(
                    turns: syncController,
                    child: const Icon(
                      Icons.sync,
                      size: 14,
                      color: _StitchColors.primaryContainer,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      status,
                      textAlign: TextAlign.center,
                      style: _StitchTextStyles.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        const Column(
          children: [
            Text(
              '© 2025 DragHub Indonesia Motorsport',
              style: _StitchTextStyles.legal,
            ),
            SizedBox(height: 2),
            Text(
              'FEDERASI OLAHRAGA SEPEDA MOTOR & MOBIL INDONESIA',
              style: _StitchTextStyles.legalOrganization,
            ),
          ],
        ),
      ],
    );
  }
}

class _TopRightGeometry extends StatelessWidget {
  const _TopRightGeometry();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 12 * math.pi / 180,
      child: const SizedBox(
        width: 256,
        height: 256,
        child: CustomPaint(painter: _TopRightPainter()),
      ),
    );
  }
}

class _BottomLeftGeometry extends StatelessWidget {
  const _BottomLeftGeometry();

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.8,
      child: const SizedBox(
        width: 224,
        height: 224,
        child: CustomPaint(painter: _BottomLeftPainter()),
      ),
    );
  }
}

class _TopRightPainter extends CustomPainter {
  const _TopRightPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 200;
    canvas.scale(scale);

    final primaryFixed = Paint()
      ..color = _StitchColors.primaryFixed.withValues(alpha: 0.4);
    final primaryContainer15 = Paint()
      ..color = _StitchColors.primaryContainer.withValues(alpha: 0.15);
    final primaryContainer25 = Paint()
      ..color = _StitchColors.primaryContainer.withValues(alpha: 0.25);

    canvas.drawPath(
      _polygon(const [
        Offset(120, 0),
        Offset(200, 0),
        Offset(160, 200),
        Offset(80, 200),
      ]),
      primaryFixed,
    );
    canvas.drawPath(
      _polygon(const [
        Offset(150, 0),
        Offset(185, 0),
        Offset(125, 200),
        Offset(90, 200),
      ]),
      primaryContainer15,
    );
    canvas.drawPath(
      _polygon(const [
        Offset(175, 0),
        Offset(200, 0),
        Offset(155, 200),
        Offset(130, 200),
      ]),
      primaryContainer25,
    );

    final dot = Paint()..color = _StitchColors.primary.withValues(alpha: 0.3);
    final faintDot = Paint()
      ..color = _StitchColors.primary.withValues(alpha: 0.2);
    for (final point in const [
      Offset(90, 50),
      Offset(110, 50),
      Offset(130, 50),
    ]) {
      canvas.drawCircle(point, 2, dot);
    }
    for (final point in const [Offset(100, 70), Offset(120, 70)]) {
      canvas.drawCircle(point, 2, faintDot);
    }
  }

  Path _polygon(List<Offset> points) {
    return Path()..addPolygon(points, true);
  }

  @override
  bool shouldRepaint(covariant _TopRightPainter oldDelegate) => false;
}

class _BottomLeftPainter extends CustomPainter {
  const _BottomLeftPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 180;
    canvas.scale(scale);

    final surface = Paint()
      ..color = _StitchColors.surfaceContainer.withValues(alpha: 0.6);
    final primaryFixed = Paint()
      ..color = _StitchColors.primaryFixed.withValues(alpha: 0.5);
    final primaryContainer = Paint()
      ..color = _StitchColors.primaryContainer.withValues(alpha: 0.3);

    canvas.drawPath(_path('M-20,140 L120,0 L150,0 L10,140 Z'), surface);
    canvas.drawPath(_path('M0,170 L140,30 L160,30 L20,170 Z'), primaryFixed);
    canvas.drawPath(
      _path('M20,180 L160,40 L168,40 L28,180 Z'),
      primaryContainer,
    );
  }

  Path _path(String source) {
    final path = Path();
    final points = source
        .replaceAll(RegExp(r'[A-Z]'), '')
        .trim()
        .split(RegExp(r'[ ,]+'))
        .where((part) => part.isNotEmpty)
        .map(double.parse)
        .toList();
    path.moveTo(points[0], points[1]);
    for (var index = 2; index < points.length; index += 2) {
      path.lineTo(points[index], points[index + 1]);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _BottomLeftPainter oldDelegate) => false;
}

class _StitchColors {
  const _StitchColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainer = Color(0xFFE7EEFF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const tertiary = Color(0xFF006847);
  static const tertiaryContainer = Color(0xFF00845A);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _StitchTextStyles {
  const _StitchTextStyles._();

  static const wordmark = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 36,
    height: 44 / 36,
    letterSpacing: -1.08,
    fontWeight: FontWeight.w700,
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
  static const labelSmallTechnical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const labelMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
  static const badge = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: _StitchColors.onSurfaceVariant,
  );
  static const legal = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
  static const legalOrganization = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    height: 12 / 9,
    letterSpacing: 1.08,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurfaceVariant,
  );
}

class _StitchShadows {
  const _StitchShadows._();

  static const small = BoxShadow(
    color: Color(0x14000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const medium = BoxShadow(
    color: Color(0x1A000000),
    blurRadius: 8,
    offset: Offset(0, 4),
  );
}

const _logoUrl =
    'https://lh3.googleusercontent.com/aida/ALJJyrD4dO2Z99jn88LsAXATv85Xvd1e0eGb_RJP6Ph-ILdTF109jdPR9glPiZdvfj-vP1hrenpUIJbSpww9cmIqf6RJAP0zWHZWHivhid46BFrT1yX5D6LJTq0mzNdU6oWpHBurQ5GCMvUtaOKzLF4prEe_OPFMjZ68l-qQ85Uuvie-b37PomfjjCYDf2FukXWGUMBqvQgGZn_KCBVyqEn9ZmQOVtJtKYpE6lRPIc5yrCKy';
