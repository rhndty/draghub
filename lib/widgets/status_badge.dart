import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.label,
    this.compact = false,
  });

  final String status;
  final String? label;
  final bool compact;

  static const Map<String, String> _labels = {
    'DRAFT': 'DRAFT',
    'PUBLISHED': 'DIPUBLIKASIKAN',
    'ONGOING': 'BERLANGSUNG',
    'COMPLETED': 'SELESAI',
    'PENDING': 'MENUNGGU',
    'PAID': 'LUNAS',
    'REJECTED': 'DITOLAK',
    'PASSED': 'LOLOS',
    'DISQUALIFIED': 'DISKUALIFIKASI',
    'ABSENT': 'TIDAK HADIR',
    'BREAKOUT': 'BREAKOUT',
    'JUMP_START': 'JUMP START',
    'DNF': 'DNF',
  };

  Color get _color {
    switch (status.toUpperCase()) {
      case 'PUBLISHED':
      case 'PAID':
      case 'PASSED':
        return AppColors.success;
      case 'ONGOING':
      case 'DISQUALIFIED':
      case 'REJECTED':
      case 'ABSENT':
      case 'BREAKOUT':
      case 'JUMP_START':
      case 'DNF':
        return AppColors.primary;
      case 'COMPLETED':
        return AppColors.technical;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label ?? _labels[status.toUpperCase()] ?? status.replaceAll('_', ' '),
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
