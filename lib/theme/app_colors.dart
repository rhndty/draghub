import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = Color(0xFFE11D48);
  static const Color technical = Color(0xFF0284C7);
  static const Color success = Color(0xFF10B981);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color border = Color(0xFFE2E8F0);
  static const Color inputBackground = surface;
  static const Color toggleBackground = Color(0xFFF1F5F9);

  // Compatibility aliases for existing screens during incremental migration.
  static const Color primaryMaroon = primary;
  static const Color textDark = textPrimary;
  static const Color textMuted = textSecondary;
  static const Color textSubtitle = textSecondary;
  static const Color borderLight = border;
  static const Color segmentBackground = toggleBackground;
  static const Color cardBackground = surface;
  static const Color textBadge = textSecondary;
}
