import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../models/race_result_model.dart';
import '../services/event_service.dart';
import '../services/registration_service.dart';
import '../services/telemetry_service.dart';
import '../theme/app_theme.dart';
import 'edit_profile_screen.dart';
import 'rider/scrut_result_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(
        backgroundColor: _ProfileColors.surface,
        body: Center(child: Text('Sesi rider tidak ditemukan.')),
      );
    }

    return Scaffold(
      backgroundColor: _ProfileColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _ProfileHeader(),
            Expanded(
              child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .snapshots(),
                builder: (context, profileSnapshot) {
                  final profile =
                      profileSnapshot.data?.data() ?? const <String, dynamic>{};
                  return StreamBuilder<List<EventModel>>(
                    stream: EventService().getEventsStream(),
                    builder: (context, eventsSnapshot) {
                      final events =
                          eventsSnapshot.data ?? const <EventModel>[];
                      final eventsById = <String, EventModel>{
                        for (final event in events) event.eventId: event,
                      };
                      return StreamBuilder<List<EventRegistrationModel>>(
                        stream: RegistrationService().getMyRegistrationsStream(
                          userId: uid,
                        ),
                        builder: (context, registrationSnapshot) {
                          final registrations =
                              registrationSnapshot.data ??
                              const <EventRegistrationModel>[];
                          final disqualified = registrations
                              .where(
                                (registration) =>
                                    registration.scrutineeringStatus ==
                                    ScrutineeringStatus.disqualified,
                              )
                              .toList();
                          final podiumCount = _countPodiums(
                            registrations: registrations,
                            eventsById: eventsById,
                          );

                          return ListView(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                            children: [
                              _StatusBanner(profile: profile),
                              const SizedBox(height: 12),
                              _ProfileCard(
                                data: profile,
                                registrationCount: registrations.length,
                                podiumCount: podiumCount,
                                disqualificationCount: disqualified.length,
                                onEditPhoto: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _DisqualificationLog(registrations: disqualified),
                              const SizedBox(height: 12),
                              _ProfileMenu(
                                onHistory: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => _RaceHistoryScreen(
                                      registrations: registrations,
                                      eventsById: eventsById,
                                    ),
                                  ),
                                ),
                                onDisqualificationLog: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        _DisqualificationArchiveScreen(
                                          registrations: disqualified,
                                          eventsById: eventsById,
                                        ),
                                  ),
                                ),
                                onEdit: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(),
                                  ),
                                ),
                                onSupport: () => _showSupportSheet(context),
                              ),
                              const SizedBox(height: 16),
                              _LogoutButton(
                                onPressed: () => FirebaseAuth.instance.signOut(),
                              ),
                              const SizedBox(height: 10),
                              const _VersionFooter(),
                            ],
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static int _countPodiums({
    required List<EventRegistrationModel> registrations,
    required Map<String, EventModel> eventsById,
  }) {
    var count = 0;
    for (final registration in registrations) {
      final event = eventsById[registration.eventId];
      if (event == null || event.status != 'COMPLETED') continue;
      final podium = event.podium ?? const <Map<String, dynamic>>[];
      final onPodium = podium.any(
        (entry) =>
            entry['registrationId']?.toString() == registration.registrationId,
      );
      if (onPodium) count++;
    }
    return count;
  }

  static void _showSupportSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _ProfileColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.support_agent, color: _ProfileColors.primary),
                SizedBox(width: 8),
                Text(
                  'Bantuan & Kontak Timekeeper',
                  style: _ProfileText.sectionTitle,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Hubungi panitia pelaksana atau race control jika ada kendala absensi QR, hasil waktu balap, atau verifikasi scrutineering.',
              style: _ProfileText.bodySmall,
            ),
            const SizedBox(height: 16),
            const _SupportContactTile(
              icon: Icons.schedule,
              title: 'Jam Operasional Paddock',
              value: '08:00 – 18:00 WIB (Saat Hari Event)',
            ),
            const SizedBox(height: 8),
            _SupportContactTile(
              icon: Icons.chat_outlined,
              title: 'WhatsApp Race Control / Timekeeper',
              value: '+62 812-3456-7890',
              onCopy: () {
                Clipboard.setData(
                  const ClipboardData(text: '+62 812-3456-7890'),
                );
                Navigator.pop(sheetContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Nomor WhatsApp timekeeper disalin.'),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _SupportContactTile(
              icon: Icons.email_outlined,
              title: 'Email Panitia DragHub',
              value: 'racecontrol@draghub.id',
              onCopy: () {
                Clipboard.setData(
                  const ClipboardData(text: 'racecontrol@draghub.id'),
                );
                Navigator.pop(sheetContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Email panitia disalin.')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportContactTile extends StatelessWidget {
  const _SupportContactTile({
    required this.icon,
    required this.title,
    required this.value,
    this.onCopy,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _ProfileColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _ProfileColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _ProfileText.bodySmall),
                Text(value, style: _ProfileText.menuTitle),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              onPressed: onCopy,
              tooltip: 'Salin',
              icon: const Icon(Icons.copy, size: 18),
            ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xE6FFFFFF),
        boxShadow: [_ProfileShadows.header],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: _ProfileColors.primaryContainer,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: const Icon(
              Icons.sports_motorsports,
              size: 20,
              color: _ProfileColors.onPrimary,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'PROFIL DAN LOG DISKUALIFIKASI PRIBADI',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ProfileText.headerTitle,
            ),
          ),
          IconButton(
            onPressed: () {},
            tooltip: 'Pemberitahuan balapan',
            icon: const Icon(
              Icons.notifications,
              color: _ProfileColors.onSurfaceVariant,
            ),
          ),
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: _ProfileColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              size: 18,
              color: _ProfileColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.profile});

  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final scrutStatus = profile['scrutineeringStatus']?.toString();
    final status = scrutStatus == 'DISQUALIFIED'
        ? 'Status Scrutineering: Perlu Tinjauan'
        : 'Status Scrutineering: Lolos Uji';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _ProfileColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_ProfileShadows.small],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              children: [
                SizedBox(
                  width: 10,
                  height: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scrutStatus == 'DISQUALIFIED'
                          ? _ProfileColors.error
                          : _ProfileColors.tertiaryContainer,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(status, style: _ProfileText.smallLabel)),
              ],
            ),
          ),
          const Text('DRAGHUB RIDER', style: _ProfileText.technicalPrimary),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.data,
    required this.registrationCount,
    required this.podiumCount,
    required this.disqualificationCount,
    required this.onEditPhoto,
  });

  final Map<String, dynamic> data;
  final int registrationCount;
  final int podiumCount;
  final int disqualificationCount;
  final VoidCallback onEditPhoto;

  @override
  Widget build(BuildContext context) {
    final photo = data['photoUrl']?.toString();
    final fullName = (data['fullName'] ?? 'Pembalap').toString();
    final email =
        (data['email'] ?? FirebaseAuth.instance.currentUser?.email ?? '')
            .toString();
    final phone = (data['phoneNumber'] ?? '').toString();
    final city = (data['city'] ?? 'Kota domisili belum diatur').toString();
    final blood = (data['bloodType'] ?? '-').toString();
    final team =
        (data['teamName'] ?? data['nickname'] ?? 'Nama tim belum diatur')
            .toString();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _ProfileColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(16)),
        boxShadow: [_ProfileShadows.card],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: _ProfileColors.surfaceContainer,
                    backgroundImage: photo == null || photo.isEmpty
                        ? null
                        : NetworkImage(photo),
                    child: photo == null || photo.isEmpty
                        ? const Icon(
                            Icons.person,
                            size: 38,
                            color: _ProfileColors.onSurfaceVariant,
                          )
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: IconButton(
                      onPressed: onEditPhoto,
                      tooltip: 'Ubah foto profil',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 28,
                        height: 28,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: _ProfileColors.primaryContainer,
                        foregroundColor: _ProfileColors.onPrimary,
                        shape: const CircleBorder(),
                      ),
                      icon: const Icon(Icons.photo_camera, size: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ProfileText.profileName,
                          ),
                        ),
                        Text(
                          '#${data['favoriteStartNumber'] ?? '---'}',
                          style: _ProfileText.startNumber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(team, style: _ProfileText.teamName),
                    const SizedBox(height: 4),
                    _ContactLine(icon: Icons.mail, text: email),
                    if (phone.isNotEmpty)
                      _ContactLine(icon: Icons.call, text: phone),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              const _ProfileBadge(
                text: 'ANGGOTA (RIDER)',
                color: _ProfileColors.primary,
                icon: Icons.stars,
              ),
              _ProfileBadge(
                text: city,
                color: _ProfileColors.secondary,
                icon: Icons.location_on,
              ),
              _ProfileBadge(
                text: 'Darah $blood',
                color: _ProfileColors.tertiary,
                icon: Icons.emergency,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'Total Balap',
                  value: '$registrationCount Event',
                ),
              ),
              Expanded(
                child: _Stat(label: 'Podium', value: '$podiumCount Podium'),
              ),
              Expanded(
                child: _Stat(
                  label: 'Log DQ',
                  value: '$disqualificationCount Catatan',
                  accent: disqualificationCount > 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: _ProfileColors.onSurfaceVariant),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _ProfileText.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({
    required this.text,
    required this.color,
    required this.icon,
  });

  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(text, style: _ProfileText.badge.copyWith(color: color)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.accent = false});

  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: accent
            ? _ProfileColors.errorLight
            : _ProfileColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(label, style: _ProfileText.bodySmall),
          Text(
            value,
            textAlign: TextAlign.center,
            style: accent
                ? _ProfileText.technicalDanger
                : _ProfileText.technical,
          ),
        ],
      ),
    );
  }
}

class _DisqualificationLog extends StatelessWidget {
  const _DisqualificationLog({required this.registrations});

  final List<EventRegistrationModel> registrations;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _ProfileColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(16)),
        boxShadow: [_ProfileShadows.card],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.policy, size: 20, color: _ProfileColors.primary),
                  SizedBox(width: 6),
                  Text(
                    'Log Diskualifikasi & Penalti',
                    style: _ProfileText.sectionTitle,
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _ProfileColors.tertiaryFixed,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  registrations.isEmpty ? 'Status: AMAN' : 'Status: AKTIF',
                  style: _ProfileText.legalBadge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Catatan diskualifikasi resmi akibat pelanggaran spek / kecurangan saat scrutineering (bukan breakout waktu).',
            style: _ProfileText.bodySmall,
          ),
          const SizedBox(height: 10),
          if (registrations.isEmpty)
            const _NoDisqualification()
          else
            ...registrations.map(
              (registration) =>
                  _DisqualificationItem(registration: registration),
            ),
        ],
      ),
    );
  }
}

class _DisqualificationItem extends StatelessWidget {
  const _DisqualificationItem({required this.registration});

  final EventRegistrationModel registration;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EventModel?>(
      future: EventService().getEventById(registration.eventId),
      builder: (context, snapshot) {
        final event = snapshot.data;
        final limit = event?.maxPistonDiameterMm;
        final actual = registration.measuredPistonMm;
        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _ProfileColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      event?.title ?? 'Event ${registration.eventId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _ProfileText.menuTitle,
                    ),
                  ),
                  const _DqBadge(),
                ],
              ),
              const SizedBox(height: 6),
              _CauseLine(
                icon: Icons.warning,
                text:
                    'Ukuran aktual: ${actual == null ? '-' : _decimal(actual)} mm • Batas kelas: ${limit == null ? '-' : _decimal(limit)} mm',
              ),
              const SizedBox(height: 4),
              _CauseLine(
                icon: Icons.gavel,
                text:
                    registration.disqualificationReason ??
                    'Alasan diskualifikasi tidak tercatat.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DqBadge extends StatelessWidget {
  const _DqBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: _ProfileColors.errorLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text('DISQUALIFIED', style: _ProfileText.errorBadge),
    );
  }
}

class _CauseLine extends StatelessWidget {
  const _CauseLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: _ProfileColors.primary),
        const SizedBox(width: 5),
        Expanded(child: Text(text, style: _ProfileText.bodySmallOnSurface)),
      ],
    );
  }
}

class _NoDisqualification extends StatelessWidget {
  const _NoDisqualification();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _ProfileColors.greenLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle, size: 18, color: _ProfileColors.tertiary),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Belum ada catatan diskualifikasi pribadi pada event yang diikuti.',
              style: _ProfileText.bodySmallOnSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileMenu extends StatelessWidget {
  const _ProfileMenu({
    required this.onHistory,
    required this.onDisqualificationLog,
    required this.onEdit,
    required this.onSupport,
  });

  final VoidCallback onHistory;
  final VoidCallback onDisqualificationLog;
  final VoidCallback onEdit;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    final items = [
      _MenuItem(
        Icons.emoji_events,
        'Riwayat Balap',
        'Lihat event yang sudah diikuti, catatan waktu, dan podium',
        onHistory,
      ),
      _MenuItem(
        Icons.flag_circle,
        'Log Diskualifikasi Lengkap',
        'Catatan pelanggaran spek / kecurangan saat scrutineering',
        onDisqualificationLog,
      ),
      _MenuItem(
        Icons.lock_reset,
        'Pengaturan Akun & Keamanan',
        'Data diri, kontak darurat, dan profil pembalap',
        onEdit,
      ),
      _MenuItem(
        Icons.support_agent,
        'Bantuan & Kontak Timekeeper',
        'Hubungi panitia pelaksana dan race control',
        onSupport,
      ),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: _ProfileColors.surfaceContainerLowest,
        borderRadius: BorderRadius.all(Radius.circular(16)),
        boxShadow: [_ProfileShadows.card],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _MenuTile(item: items[index]),
            if (index < items.length - 1)
              const Divider(height: 1, indent: 64, endIndent: 16),
          ],
        ],
      ),
    );
  }
}

class _MenuItem {
  const _MenuItem(this.icon, this.title, this.subtitle, this.onTap);
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item});

  final _MenuItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _ProfileColors.primaryFixed,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                item.icon,
                size: 20,
                color: _ProfileColors.primaryContainer,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: _ProfileText.menuTitle),
                  Text(item.subtitle, style: _ProfileText.bodySmall),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: _ProfileColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.logout),
        label: const Text('Keluar dari Akun Rider'),
        style: OutlinedButton.styleFrom(
          foregroundColor: _ProfileColors.primaryContainer,
          backgroundColor: _ProfileColors.surfaceContainerLowest,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: _ProfileText.button,
        ),
      ),
    );
  }
}

class _VersionFooter extends StatelessWidget {
  const _VersionFooter();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Text(
          'DRAGHUB RIDER APP v2.4.0 (BUILD 2025)',
          style: _ProfileText.technicalSmall,
        ),
        SizedBox(height: 2),
        Text(
          'DragHub Indonesia Racing Division',
          textAlign: TextAlign.center,
          style: _ProfileText.bodySmall,
        ),
      ],
    );
  }
}

class _RaceHistoryScreen extends StatelessWidget {
  const _RaceHistoryScreen({
    required this.registrations,
    required this.eventsById,
  });

  final List<EventRegistrationModel> registrations;
  final Map<String, EventModel> eventsById;

  @override
  Widget build(BuildContext context) {
    final participated = registrations.where((registration) {
      final event = eventsById[registration.eventId];
      return registration.paymentStatus == PaymentStatus.paid &&
          (event?.status == 'COMPLETED' ||
              event?.status == 'ONGOING' ||
              registration.attendanceStatus == AttendanceStatus.present);
    }).toList();

    return Scaffold(
      backgroundColor: _ProfileColors.surface,
      appBar: AppBar(title: const Text('Riwayat Balap')),
      body: participated.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history,
                      size: 48,
                      color: _ProfileColors.onSurfaceVariant,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Belum ada riwayat balap',
                      style: _ProfileText.sectionTitle,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Event balap yang sudah kamu ikuti akan tampil di sini.',
                      textAlign: TextAlign.center,
                      style: _ProfileText.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: participated.length,
              itemBuilder: (context, index) {
                final registration = participated[index];
                final event = eventsById[registration.eventId];
                return _RaceHistoryCard(
                  registration: registration,
                  event: event,
                );
              },
            ),
    );
  }
}

class _RaceHistoryCard extends StatelessWidget {
  const _RaceHistoryCard({required this.registration, required this.event});

  final EventRegistrationModel registration;
  final EventModel? event;

  int? get _podiumRank {
    if (event == null || event!.status != 'COMPLETED') return null;
    for (final entry in event!.podium ?? const <Map<String, dynamic>>[]) {
      if (entry['registrationId']?.toString() == registration.registrationId) {
        return (entry['rank'] as num?)?.toInt();
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final rank = _podiumRank;
    return FutureBuilder<RaceResultModel?>(
      future: TelemetryService().getResult(registration.registrationId),
      builder: (context, snapshot) {
        final result = snapshot.data;
        final isBreakout = result?.status == RaceResultStatus.breakout;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: _ProfileColors.surfaceContainerLowest,
            borderRadius: BorderRadius.all(Radius.circular(14)),
            boxShadow: [_ProfileShadows.card],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      event?.title ?? 'Event ${registration.eventId}',
                      style: _ProfileText.menuTitle,
                    ),
                  ),
                  if (rank != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3CD),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'JUARA #$rank',
                        style: _ProfileText.badge.copyWith(
                          color: const Color(0xFF8A5A00),
                        ),
                      ),
                    )
                  else
                    Text(
                      event?.status ?? '-',
                      style: _ProfileText.technicalSmall,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${registration.bikeName} • No. Start #${registration.assignedStartNumber?.toString().padLeft(3, '0') ?? '---'}',
                style: _ProfileText.bodySmall,
              ),
              if (event != null)
                Text(
                  '${event!.location} • Braket ${event!.bracketSeconds.toStringAsFixed(1)} dtk',
                  style: _ProfileText.bodySmall,
                ),
              const SizedBox(height: 8),
              if (result != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isBreakout
                        ? _ProfileColors.errorLight
                        : _ProfileColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Waktu: ${result.totalTime.toStringAsFixed(3)} dtk',
                            style: _ProfileText.technical,
                          ),
                          Text(
                            result.status.value,
                            style: isBreakout ||
                                    result.status == RaceResultStatus.jumpStart ||
                                    result.status == RaceResultStatus.dnf
                                ? _ProfileText.errorBadge
                                : _ProfileText.legalBadge,
                          ),
                        ],
                      ),
                      Text(
                        'RT ${result.reactionTime.toStringAsFixed(3)}s • ET ${result.elapsedTime.toStringAsFixed(3)}s',
                        style: _ProfileText.bodySmall,
                      ),
                      if (isBreakout)
                        const Text(
                          'Waktu lebih cepat dari batas braket — didiskualifikasi dari podium.',
                          style: _ProfileText.errorBadge,
                        ),
                    ],
                  ),
                ),
              if (event != null &&
                  registration.scrutineeringStatus !=
                      ScrutineeringStatus.pending) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ScrutResultScreen(
                          event: event!,
                          registration: registration,
                        ),
                      ),
                    ),
                    child: const Text('Lihat Hasil Scrut & Podium'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DisqualificationArchiveScreen extends StatelessWidget {
  const _DisqualificationArchiveScreen({
    required this.registrations,
    required this.eventsById,
  });

  final List<EventRegistrationModel> registrations;
  final Map<String, EventModel> eventsById;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ProfileColors.surface,
      appBar: AppBar(title: const Text('Log Diskualifikasi Scrutineering')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _ProfileColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Daftar ini mencatat diskualifikasi akibat pelanggaran spek / kecurangan saat inspeksi scrutineering (bukan penalti waktu breakout di lintasan).',
              style: _ProfileText.bodySmall,
            ),
          ),
          const SizedBox(height: 12),
          if (registrations.isEmpty)
            const _NoDisqualification()
          else
            ...registrations.map((registration) {
              final event = eventsById[registration.eventId];
              final limit = event?.maxPistonDiameterMm;
              final actual = registration.measuredPistonMm;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: _ProfileColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  boxShadow: [_ProfileShadows.card],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            event?.title ?? 'Event ${registration.eventId}',
                            style: _ProfileText.menuTitle,
                          ),
                        ),
                        const _DqBadge(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${registration.bikeName} • No. Start #${registration.assignedStartNumber ?? '-'}',
                      style: _ProfileText.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    _CauseLine(
                      icon: Icons.straighten,
                      text:
                          'Ukuran aktual: ${actual == null ? '-' : _decimal(actual)} mm • Batas kelas: ${limit == null ? '-' : _decimal(limit)} mm',
                    ),
                    const SizedBox(height: 4),
                    _CauseLine(
                      icon: Icons.gavel,
                      text:
                          registration.disqualificationReason ??
                          'Pelanggaran spesifikasi scrutineering.',
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

String _decimal(double value) => value.toStringAsFixed(1).replaceAll('.', ',');

class _ProfileColors {
  const _ProfileColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainer = Color(0xFFE7EEFF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const tertiary = Color(0xFF006847);
  static const tertiaryContainer = Color(0xFF00845A);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const error = Color(0xFFBA1A1A);
  static const errorLight = Color(0xFFFFF1F0);
  static const greenLight = Color(0xFFE9FBEF);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _ProfileText {
  const _ProfileText._();

  static const headerTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _ProfileColors.onSurface,
  );
  static const profileName = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: _ProfileColors.onSurface,
  );
  static const startNumber = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    color: _ProfileColors.primaryContainer,
  );
  static const teamName = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
    color: _ProfileColors.onSurfaceVariant,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _ProfileColors.onSurfaceVariant,
  );
  static const bodySmallOnSurface = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _ProfileColors.onSurface,
  );
  static const smallLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _ProfileColors.onSurface,
  );
  static const technicalPrimary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ProfileColors.primary,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ProfileColors.onSurface,
  );
  static const technicalDanger = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ProfileColors.error,
  );
  static const badge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
  );
  static const legalBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _ProfileColors.tertiary,
  );
  static const errorBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _ProfileColors.error,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _ProfileColors.onSurface,
  );
  static const menuTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
    color: _ProfileColors.onSurface,
  );
  static const button = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    letterSpacing: 0.14,
    fontWeight: FontWeight.w600,
  );
  static const technicalSmall = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w700,
    color: _ProfileColors.onSurfaceVariant,
  );
}

class _ProfileShadows {
  const _ProfileShadows._();
  static const header = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 8,
    offset: Offset(0, 1),
  );
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
}
