import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class DragHubRoleHeader extends StatelessWidget {
  const DragHubRoleHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.roleLabel,
    required this.icon,
    required this.onLogout,
    this.onBack,
  });

  final String title;
  final String subtitle;
  final String roleLabel;
  final IconData icon;
  final VoidCallback onLogout;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top,
      left: 16,
      right: 12,
    ),
    decoration: const BoxDecoration(
      color: Color(0xFFF9F9FF),
      boxShadow: [
        BoxShadow(
          color: Color(0x0A000000),
          blurRadius: 8,
          offset: Offset(0, 1),
        ),
      ],
    ),
    child: SizedBox(
      height: 64,
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back),
            )
          else
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFE11D48),
                borderRadius: BorderRadius.circular(9),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40E11D48),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _RoleHeaderText.title,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _RoleBadge(label: roleLabel),
                  ],
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _RoleHeaderText.subtitle,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            tooltip: 'Pemberitahuan',
            icon: const Icon(Icons.notifications_none),
          ),
          IconButton(
            onPressed: onLogout,
            tooltip: 'Keluar dari akun',
            icon: const Icon(Icons.logout_rounded),
            style: IconButton.styleFrom(
              foregroundColor: const Color(0xFFB80035),
              backgroundColor: const Color(0xFFFFDADA).withValues(alpha: .45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: const Color(0xFFFFDADA),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(label, style: _RoleHeaderText.badge),
  );
}

class _RoleHeaderText {
  const _RoleHeaderText._();

  static const title = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: Color(0xFF111C2D),
  );
  static const subtitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    color: Color(0xFF5C3F40),
  );
  static const badge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 9,
    letterSpacing: .2,
    fontWeight: FontWeight.w700,
    color: Color(0xFFB80035),
  );
}
