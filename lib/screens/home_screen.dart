import 'package:flutter/material.dart';

import '../models/event_model.dart';
import '../services/event_service.dart';
import '../theme/app_theme.dart';
import '../widgets/event_card.dart';
import 'profile_screen.dart';
import 'rider/event_detail_screen.dart';
import 'rider/explore_events_screen.dart';
import 'rider/garage_screen.dart';
import 'rider/ticket_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _eventService = EventService();
  final _searchController = TextEditingController();
  late final Stream<List<EventModel>> _eventsStream;
  int _index = 0;
  String _filter = 'semua';

  @override
  void initState() {
    super.initState();
    // Keep one Firestore subscription for the lifetime of this screen. Creating
    // a new stream from build() on every keystroke/filter change can repeatedly
    // cancel and recreate the listener, which leaves the body in an unstable
    // loading state on slower devices.
    _eventsStream = _createEventsStream();
  }

  Stream<List<EventModel>> _createEventsStream() {
    try {
      return _eventService.getEventsStream().handleError((error, stackTrace) {
        debugPrint('Rider home event stream error: $error');
        if (stackTrace is StackTrace) {
          debugPrintStack(stackTrace: stackTrace);
        }
      });
    } catch (error, stackTrace) {
      debugPrint('Rider home event stream could not start: $error');
      debugPrintStack(stackTrace: stackTrace);
      return Stream<List<EventModel>>.value(const <EventModel>[]);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHome(),
      const ExploreEventsScreen(),
      const TicketScreen(),
      const GarageScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      backgroundColor: _StitchColors.surface,
      body: pages[_index],
      bottomNavigationBar: _RiderBottomNav(
        currentIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
      ),
    );
  }

  Widget _buildHome() {
    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<EventModel>>(
        stream: _eventsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Column(
              children: [
                const _HomeTopBar(),
                Expanded(
                  child: _StreamErrorState(
                    message: 'Event belum dapat dimuat. Silakan coba lagi.',
                    onRetry: () => setState(() {}),
                  ),
                ),
              ],
            );
          }

          final events = (snapshot.data ?? const <EventModel>[])
              .where(
                (event) =>
                    event.status == 'PUBLISHED' ||
                    event.status == 'ONGOING' ||
                    event.status == 'COMPLETED',
              )
              .where(_matchesFilter)
              .where(_matchesSearch)
              .toList();
          final active = events
              .where((event) => event.status == 'ONGOING')
              .toList();
          final otherEvents = events
              .where((event) => event.status != 'ONGOING')
              .toList();

          return Column(
            children: [
              _HomeTopBar(),
              Expanded(
                child: RefreshIndicator(
                  color: _StitchColors.primaryContainer,
                  onRefresh: () async {},
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        sliver: SliverToBoxAdapter(child: _LocationRow()),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: _PromoBanner(
                            controller: _searchController,
                            onSearchChanged: (_) => setState(() {}),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        sliver: SliverToBoxAdapter(
                          child: _FilterChips(
                            selected: _filter,
                            onSelected: (filter) =>
                                setState(() => _filter = filter),
                          ),
                        ),
                      ),
                      if (snapshot.connectionState == ConnectionState.waiting)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (events.isEmpty)
                        const SliverToBoxAdapter(child: _EmptyEvents())
                      else ...[
                        if (active.isNotEmpty) ...[
                          const SliverToBoxAdapter(
                            child: _SectionHeader(
                              title: 'Event Sedang Berlangsung',
                              live: true,
                              trailing: 'Lihat Semua',
                            ),
                          ),
                          _eventList(active),
                        ],
                        if (otherEvents.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: _SectionHeader(
                              title: _filter == 'selesai'
                                  ? 'Event Selesai'
                                  : 'Event Mendatang',
                              trailing: _filter == 'selesai'
                                  ? 'Riwayat'
                                  : 'Kalender 2025',
                            ),
                          ),
                          _eventList(otherEvents),
                        ],
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 12)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  SliverPadding _eventList(List<EventModel> events) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          try {
            final event = events[index];
            return EventCard(
              event: event,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EventDetailScreen(event: event),
                ),
              ),
            );
          } catch (error, stackTrace) {
            debugPrint('Failed to render home event card: $error');
            debugPrintStack(stackTrace: stackTrace);
            return const _EventCardError();
          }
        }, childCount: events.length),
      ),
    );
  }

  bool _matchesSearch(EventModel event) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return true;
    return '${event.title} ${event.location}'.toLowerCase().contains(query);
  }

  bool _matchesFilter(EventModel event) {
    switch (_filter) {
      case 'matic':
        return event.vehicleType == 'MATIC';
      case 'kopling':
        return event.vehicleType == 'KOPLING';
      case 'berlangsung':
        return event.status == 'ONGOING';
      case 'selesai':
        return event.status == 'COMPLETED';
      default:
        return true;
    }
  }
}

class _EventCardError extends StatelessWidget {
  const _EventCardError();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_StitchShadows.small],
      ),
      child: const Row(
        children: [
          Icon(Icons.warning_amber, color: _StitchColors.onSurfaceVariant),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Detail event tidak dapat ditampilkan.',
              style: _StitchTextStyles.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/*
  The remaining Home widgets intentionally stay below the state object.  The
  card builder above is isolated so a malformed Firestore event cannot make
  the entire Rider home body fail during a frame.
*/

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Color(0xE6FFFFFF),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('BERANDA RIDER', style: _StitchTextStyles.topTitle),
          Row(
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications),
                color: _StitchColors.onSurfaceVariant,
                tooltip: 'Notifikasi',
              ),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: _StitchColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person,
                  size: 18,
                  color: _StitchColors.onPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: _StitchColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [_StitchShadows.small],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.location_on,
                size: 18,
                color: _StitchColors.primaryContainer,
              ),
              SizedBox(width: 4),
              Text(
                'Bekasi • Sirkuit Sentul',
                style: _StitchTextStyles.labelMedium,
              ),
              SizedBox(width: 4),
              Icon(
                Icons.expand_more,
                size: 16,
                color: _StitchColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _StitchColors.primaryFixed,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [_StitchShadows.small],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              SizedBox(
                width: 8,
                height: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _StitchColors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              SizedBox(width: 4),
              Text('RIDER', style: _StitchTextStyles.badge),
            ],
          ),
        ),
      ],
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.controller, required this.onSearchChanged});

  final TextEditingController controller;
  final ValueChanged<String> onSearchChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _StitchColors.primaryFixed,
            Color(0x80FFDADA),
            _StitchColors.surfaceContainerLowest,
          ],
        ),
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [_StitchShadows.small],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.sports_motorsports,
                size: 18,
                color: _StitchColors.primaryContainer,
              ),
              SizedBox(width: 4),
              Text('MUSIM BALAP 2025', style: _StitchTextStyles.badge),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Siap Gaspol di Lintasan Resmi',
            style: _StitchTextStyles.headline,
          ),
          const SizedBox(height: 4),
          const Text(
            'Cek jadwal drag race, regulasi piston, dan amankan slot balapmu',
            style: _StitchTextStyles.bodySmall,
          ),
          const SizedBox(height: 8),
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: _StitchColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [_StitchShadows.small],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.search,
                  size: 20,
                  color: _StitchColors.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    onChanged: onSearchChanged,
                    style: _StitchTextStyles.bodyMedium,
                    decoration: const InputDecoration(
                      hintText: 'Cari nama event atau sirkuit...',
                      hintStyle: _StitchTextStyles.searchHint,
                      border: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
                if (controller.text.isNotEmpty)
                  IconButton(
                    onPressed: () {
                      controller.clear();
                      onSearchChanged('');
                    },
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28),
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: _StitchColors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.selected, required this.onSelected});

  final String selected;
  final ValueChanged<String> onSelected;

  static const _filters = <String, String>{
    'semua': 'Semua',
    'matic': 'Matic',
    'kopling': 'Kopling',
    'berlangsung': 'Berlangsung',
    'selesai': 'Selesai',
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.entries.map((entry) {
          final active = entry.key == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onSelected(entry.key),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? _StitchColors.primaryContainer
                      : _StitchColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [_StitchShadows.small],
                ),
                child: Text(
                  entry.value,
                  style: _StitchTextStyles.labelMedium.copyWith(
                    color: active
                        ? _StitchColors.onPrimary
                        : _StitchColors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.trailing,
    this.live = false,
  });

  final String title;
  final String trailing;
  final bool live;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Row(
        children: [
          if (live) ...[
            const SizedBox(
              width: 10,
              height: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _StitchColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(title, style: _StitchTextStyles.sectionTitle),
          const Spacer(),
          Text(trailing, style: _StitchTextStyles.sectionTrailing),
        ],
      ),
    );
  }
}

class _EmptyEvents extends StatelessWidget {
  const _EmptyEvents();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _StitchColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_StitchShadows.small],
      ),
      child: const Column(
        children: [
          Icon(
            Icons.event_busy,
            size: 40,
            color: _StitchColors.onSurfaceVariant,
          ),
          SizedBox(height: 8),
          Text(
            'Belum ada event ditemukan',
            style: _StitchTextStyles.sectionTitle,
          ),
          SizedBox(height: 4),
          Text(
            'Coba ubah kata kunci pencarian atau pilih filter kelas lainnya.',
            textAlign: TextAlign.center,
            style: _StitchTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _StreamErrorState extends StatelessWidget {
  const _StreamErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off,
              size: 40,
              color: _StitchColors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: _StitchTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RiderBottomNav extends StatelessWidget {
  const _RiderBottomNav({
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const _items = <({IconData icon, String label})>[
    (icon: Icons.home, label: 'Beranda'),
    (icon: Icons.explore, label: 'Jelajah'),
    (icon: Icons.confirmation_number, label: 'Tiket Saya'),
    (icon: Icons.garage, label: 'Garasi'),
    (icon: Icons.person, label: 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: const BoxDecoration(
          color: Color(0xE6FFFFFF),
          boxShadow: [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, -1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (var index = 0; index < _items.length; index++)
              InkWell(
                onTap: () => onDestinationSelected(index),
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 64,
                  height: 56,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _items[index].icon,
                        color: currentIndex == index
                            ? _StitchColors.primary
                            : _StitchColors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _items[index].label,
                        textAlign: TextAlign.center,
                        style: _StitchTextStyles.navLabel.copyWith(
                          color: currentIndex == index
                              ? _StitchColors.primary
                              : _StitchColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StitchColors {
  const _StitchColors._();

  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const primaryFixed = Color(0xFFFFDADA);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onPrimaryFixed = Color(0xFF40000C);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _StitchTextStyles {
  const _StitchTextStyles._();

  static const topTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -0.2,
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
  static const badge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onPrimaryFixed,
  );
  static const headline = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 24,
    height: 32 / 24,
    letterSpacing: -0.48,
    fontWeight: FontWeight.w700,
    color: _StitchColors.onSurface,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _StitchColors.onSurfaceVariant,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _StitchColors.onSurface,
  );
  static const searchHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: Color(0x995C3F40),
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _StitchColors.onSurface,
  );
  static const sectionTrailing = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _StitchColors.primaryContainer,
  );
  static const navLabel = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
  );
}

class _StitchShadows {
  const _StitchShadows._();

  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
}
