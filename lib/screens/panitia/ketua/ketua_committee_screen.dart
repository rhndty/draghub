import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../models/user_model.dart';
import '../../../theme/app_theme.dart';

/// Read-only committee directory and controlled role-change entry point.
/// The actual role mutation remains protected by Firestore rules/services.
class KetuaCommitteeScreen extends StatelessWidget {
  const KetuaCommitteeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _CommitteeColors.surface,
      appBar: AppBar(title: const Text('Manajemen Pengurus')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          final members = (snapshot.data?.docs ?? const []).where((doc) {
            final role = (doc.data()['role'] ?? '').toString();
            return role != UserRole.member.value;
          }).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              const Text(
                'STRUKTUR PENGURUS & GANTI KETUA',
                style: _CommitteeText.heading,
              ),
              const SizedBox(height: 6),
              const Text(
                'Direktori pengurus komunitas. Perubahan jabatan harus melalui otorisasi resmi.',
                style: _CommitteeText.body,
              ),
              const SizedBox(height: 16),
              if (members.isEmpty)
                const _CommitteeCard(
                  child: Text(
                    'Belum ada data pengurus.',
                    style: _CommitteeText.body,
                  ),
                )
              else
                ...members.map(
                  (member) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _MemberCard(data: member.data()),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) => _CommitteeCard(
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: _CommitteeColors.primaryFixed,
          child: Icon(Icons.person, color: _CommitteeColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (data['fullName'] ?? 'Pengurus').toString(),
                style: _CommitteeText.title,
              ),
              Text(
                (data['email'] ?? '-').toString(),
                style: _CommitteeText.body,
              ),
            ],
          ),
        ),
        Chip(label: Text((data['role'] ?? 'anggota').toString().toUpperCase())),
      ],
    ),
  );
}

class _CommitteeCard extends StatelessWidget {
  const _CommitteeCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: const BoxDecoration(
      color: _CommitteeColors.white,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_CommitteeShadows.card],
    ),
    child: child,
  );
}

class _CommitteeColors {
  const _CommitteeColors._();
  static const surface = Color(0xFFF9F9FF);
  static const white = Color(0xFFFFFFFF);
  static const primary = Color(0xFFB80035);
  static const primaryFixed = Color(0xFFFFDADA);
  static const onSurface = Color(0xFF111C2D);
  static const muted = Color(0xFF5C3F40);
}

class _CommitteeText {
  const _CommitteeText._();
  static const heading = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: _CommitteeColors.onSurface,
  );
  static const title = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _CommitteeColors.onSurface,
  );
  static const body = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    color: _CommitteeColors.muted,
  );
}

class _CommitteeShadows {
  const _CommitteeShadows._();
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 6,
    offset: Offset(0, 2),
  );
}
