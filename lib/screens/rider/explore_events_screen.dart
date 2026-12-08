import 'package:flutter/material.dart';

import '../../models/event_model.dart';
import '../../services/event_service.dart';
import '../../theme/app_theme.dart';
import 'event_detail_screen.dart';

class ExploreEventsScreen extends StatefulWidget {
  const ExploreEventsScreen({super.key});

  @override
  State<ExploreEventsScreen> createState() => _ExploreEventsScreenState();
}

class _ExploreEventsScreenState extends State<ExploreEventsScreen> {
  final _eventService = EventService();
  final _searchController = TextEditingController();
  late final Stream<List<EventModel>> _eventsStream;

  String _status = 'semua';
  String _category = 'semua';

  static const _statusFilters = <String, String>{
    'semua': 'Semua',
    'dipublikasikan': 'Dipublikasikan',
    'berlangsung': 'Berlangsung',
    'selesai': 'Selesai',
  };

  static const _categoryFilters = <String, String>{
    'semua': 'Semua Kelas',
    'matic': 'Matic',
    'kopling': 'Kopling',
  };

  @override
  void initState() {
    super.initState();
    _eventsStream = _eventService.getEventsStream().handleError((
      error,
      stackTrace,
    ) {
      debugPrint('Explore event stream error: $error');
      if (stackTrace is StackTrace) {
        debugPrintStack(stackTrace: stackTrace);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EventModel> _filteredEvents(List<EventModel> source) {
    final query = _searchController.text.trim().toLowerCase();
    return source.where((event) {
      final statusMatches = switch (_status) {
        'dipublikasikan' => event.status == 'PUBLISHED',
        'berlangsung' => event.status == 'ONGOING',
        'selesai' => event.status == 'COMPLETED',
        _ =>
          event.status == 'PUBLISHED' ||
              event.status == 'ONGOING' ||
              event.status == 'COMPLETED',
      };
      final categoryMatches = switch (_category) {
        'matic' => event.vehicleType == 'MATIC',
        'kopling' => event.vehicleType == 'KOPLING',
        _ => true,
      };
      final searchable = '${event.title} ${event.className} ${event.location}'
          .toLowerCase();
      return statusMatches &&
          categoryMatches &&
          (query.isEmpty || searchable.contains(query));
    }).toList();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _status = 'semua';
      _category = 'semua';
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          const _ExploreTopBar(),
          Expanded(
            child: StreamBuilder<List<EventModel>>(
              stream: _eventsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _ExploreError(onRetry: () => setState(() {}));
                }

                final events = _filteredEvents(
                  snapshot.data ?? const <EventModel>[],
                );

                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      sliver: SliverToBoxAdapter(
                        child: _ExploreFilters(
                          searchController: _searchController,
                          status: _status,
                          category: _category,
                          statusFilters: _statusFilters,
                          categoryFilters: _categoryFilters,
                          onSearchChanged: (_) => setState(() {}),
                          onClearSearch: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          onStatusChanged: (value) =>
                              setState(() => _status = value),
                          onCategoryChanged: (value) =>
                              setState(() => _category = value),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(4, 16, 4, 0),
                      sliver: SliverToBoxAdapter(
                        child: _ResultSummary(count: events.length),
                      ),
                    ),
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        snapshot.data == null)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (events.isEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
                        sliver: SliverToBoxAdapter(
                          child: _ExploreEmpty(onReset: _resetFilters),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(0, 16, 0, 24),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final event = events[index];
                            return _ExploreEventCard(
                              event: event,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      EventDetailScreen(event: event),
                                ),
                              ),
                            );
                          }, childCount: events.length),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreTopBar extends StatelessWidget {
  const _ExploreTopBar();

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
          const Text('JELAJAH EVENT', style: _ExploreTextStyles.topTitle),
          Row(
            children: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.notifications),
                color: _ExploreColors.onSurfaceVariant,
                tooltip: 'Notifikasi',
              ),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: _ExploreColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person,
                  size: 18,
                  color: _ExploreColors.onPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExploreFilters extends StatelessWidget {
  const _ExploreFilters({
    required this.searchController,
    required this.status,
    required this.category,
    required this.statusFilters,
    required this.categoryFilters,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onStatusChanged,
    required this.onCategoryChanged,
  });

  final TextEditingController searchController;
  final String status;
  final String category;
  final Map<String, String> statusFilters;
  final Map<String, String> categoryFilters;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onStatusChanged;
  final ValueChanged<String> onCategoryChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: _ExploreColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [_ExploreShadows.small],
          ),
          child: Row(
            children: [
              const Icon(Icons.search, color: _ExploreColors.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                  style: _ExploreTextStyles.bodyMedium,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama event, kelas, atau sirkuit...',
                    hintStyle: _ExploreTextStyles.searchHint,
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ),
              if (searchController.text.isNotEmpty)
                IconButton(
                  onPressed: onClearSearch,
                  tooltip: 'Hapus pencarian',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32),
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: _ExploreColors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _ChipRow(
          values: statusFilters,
          selected: status,
          onSelected: onStatusChanged,
        ),
        const SizedBox(height: 4),
        _ChipRow(
          values: categoryFilters,
          selected: category,
          onSelected: onCategoryChanged,
          compact: true,
        ),
      ],
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({
    required this.values,
    required this.selected,
    required this.onSelected,
    this.compact = false,
  });

  final Map<String, String> values;
  final String selected;
  final ValueChanged<String> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: values.entries.map((entry) {
          final isSelected = entry.key == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onSelected(entry.key),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _ExploreColors.primary
                      : _ExploreColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [_ExploreShadows.small],
                ),
                child: Text(
                  entry.value,
                  style: _ExploreTextStyles.labelMedium.copyWith(
                    color: isSelected
                        ? _ExploreColors.onPrimary
                        : _ExploreColors.onSurfaceVariant,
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

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text.rich(
            TextSpan(
              text: 'Menampilkan ',
              children: [
                TextSpan(text: '$count', style: _ExploreTextStyles.technical),
                const TextSpan(text: ' Event Resmi'),
              ],
            ),
            style: _ExploreTextStyles.labelMediumMuted,
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.verified, size: 14, color: _ExploreColors.primary),
              SizedBox(width: 4),
              Text('Event Terverifikasi', style: _ExploreTextStyles.verified),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExploreEventCard extends StatelessWidget {
  const _ExploreEventCard({required this.event, required this.onTap});

  final EventModel event;
  final VoidCallback onTap;

  String _date(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _currency(int value) =>
      'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

  String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  String get _type => event.className.trim().isNotEmpty
      ? event.className
      : event.vehicleType == 'MATIC'
      ? 'Matic'
      : 'Kopling';

  String get _piston => '${_number(event.maxPistonDiameterMm)} mm';

  String get _bracket => '${_number(event.bracketSeconds)} detik';

  @override
  Widget build(BuildContext context) {
    final isCompleted = event.status == 'COMPLETED';
    final usedRatio = event.quota <= 0
        ? 0.0
        : (event.registeredCount / event.quota).clamp(0.0, 1.0);

    return Opacity(
      opacity: isCompleted ? 0.9 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: _ExploreColors.surfaceContainerLowest,
          borderRadius: BorderRadius.all(Radius.circular(12)),
          boxShadow: [_ExploreShadows.small],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ExplorePoster(
                    imageUrl: event.imageUrl,
                    status: event.status,
                    grayscale: isCompleted,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _ExploreTextStyles.cardTitle,
                        ),
                        const SizedBox(height: 4),
                        _MetaLine(
                          icon: Icons.location_on,
                          text: event.location,
                        ),
                        const SizedBox(height: 4),
                        _MetaLine(
                          icon: Icons.calendar_today,
                          text: _date(event.eventDate),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _ExploreColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _Spec(label: 'Tipe', value: _type),
                    ),
                    Expanded(
                      child: _Spec(
                        label: 'Batas Piston',
                        value: _piston,
                        technical: true,
                      ),
                    ),
                    Expanded(
                      child: _Spec(
                        label: 'Braket',
                        value: _bracket,
                        technical: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Biaya Pendaftaran',
                          style: _ExploreTextStyles.smallMuted,
                        ),
                        Text(
                          _currency(event.registrationFee),
                          style: TextStyle(
                            fontFamily: AppTheme.displayFont,
                            fontSize: 14,
                            height: 18 / 14,
                            letterSpacing: 0.28,
                            fontWeight: FontWeight.w700,
                            color: isCompleted
                                ? _ExploreColors.onSurfaceVariant
                                : _ExploreColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCompleted)
                    Text(
                      'Terisi ${event.registeredCount}/${event.quota} Slot',
                      style: _ExploreTextStyles.quotaMuted,
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: 'Sisa ',
                            children: [
                              TextSpan(
                                text: '${event.remainingQuota}/${event.quota}',
                                style: _ExploreTextStyles.technicalPrimary,
                              ),
                              const TextSpan(text: ' Slot'),
                            ],
                          ),
                          style: _ExploreTextStyles.quota,
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 96,
                          height: 6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: usedRatio,
                              backgroundColor:
                                  _ExploreColors.surfaceContainerHigh,
                              color: event.vehicleType == 'KOPLING'
                                  ? _ExploreColors.secondary
                                  : _ExploreColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExplorePoster extends StatelessWidget {
  const _ExplorePoster({
    required this.imageUrl,
    required this.status,
    required this.grayscale,
  });

  final String imageUrl;
  final String status;
  final bool grayscale;

  @override
  Widget build(BuildContext context) {
    final image = imageUrl.trim().isEmpty
        ? const ColoredBox(
            color: _ExploreColors.surfaceContainerLow,
            child: Center(
              child: Icon(
                Icons.sports_motorsports,
                size: 36,
                color: _ExploreColors.onSurfaceVariant,
              ),
            ),
          )
        : Image.network(
            imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: _ExploreColors.surfaceContainerLow,
              child: Center(
                child: Icon(
                  Icons.sports_motorsports,
                  size: 36,
                  color: _ExploreColors.onSurfaceVariant,
                ),
              ),
            ),
          );

    final displayedImage = grayscale
        ? ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              0.7,
              0.7,
              0.7,
              0,
              0,
              0.7,
              0.7,
              0.7,
              0,
              0,
              0.7,
              0.7,
              0.7,
              0,
              0,
              0,
              0,
              0,
              1,
              0,
            ]),
            child: image,
          )
        : image;

    return SizedBox(
      width: 96,
      height: 112,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            displayedImage,
            Positioned(
              top: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: _statusColor(status),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  statusLabel(status),
                  style: _ExploreTextStyles.statusBadge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: _ExploreColors.onSurfaceVariant),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _ExploreTextStyles.bodySmall,
          ),
        ),
      ],
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec({
    required this.label,
    required this.value,
    this.technical = false,
  });

  final String label;
  final String value;
  final bool technical;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _ExploreTextStyles.smallMuted),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: technical
              ? _ExploreTextStyles.technical
              : _ExploreTextStyles.labelMedium,
        ),
      ],
    );
  }
}

class _ExploreEmpty extends StatelessWidget {
  const _ExploreEmpty({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
      decoration: BoxDecoration(
        color: _ExploreColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [_ExploreShadows.small],
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: _ExploreColors.primaryFixed,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.sports_motorsports,
              size: 28,
              color: _ExploreColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Event Tidak Ditemukan',
            style: _ExploreTextStyles.cardTitle,
          ),
          const SizedBox(height: 4),
          const Text(
            'Belum ada jadwal balap yang cocok dengan kata kunci atau filter status yang kamu pilih.',
            textAlign: TextAlign.center,
            style: _ExploreTextStyles.bodySmall,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onReset,
            style: TextButton.styleFrom(
              backgroundColor: _ExploreColors.primary,
              foregroundColor: _ExploreColors.onPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Reset Pencarian'),
          ),
        ],
      ),
    );
  }
}

class _ExploreError extends StatelessWidget {
  const _ExploreError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off,
            size: 40,
            color: _ExploreColors.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          const Text(
            'Event belum dapat dimuat.',
            style: _ExploreTextStyles.bodyMedium,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

String statusLabel(String status) => switch (status) {
  'ONGOING' => 'BERLANGSUNG',
  'PUBLISHED' => 'DIPUBLIKASIKAN',
  'COMPLETED' => 'SELESAI',
  _ => status,
};

Color _statusColor(String status) => switch (status) {
  'ONGOING' => _ExploreColors.tertiaryFixed,
  'PUBLISHED' => _ExploreColors.secondaryFixed,
  _ => _ExploreColors.surfaceContainerHigh,
};

class _ExploreColors {
  const _ExploreColors._();

  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const surfaceContainerHigh = Color(0xFFDEE8FF);
  static const primary = Color(0xFFB80035);
  static const primaryFixed = Color(0xFFFFDADA);
  static const secondary = Color(0xFF006398);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const tertiaryFixed = Color(0xFF6FFBBE);
  static const onPrimary = Color(0xFFFFFFFF);
  static const onSurface = Color(0xFF111C2D);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _ExploreTextStyles {
  const _ExploreTextStyles._();

  static const topTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    height: 28 / 20,
    letterSpacing: -0.2,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurface,
  );
  static const labelMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurface,
  );
  static const labelMediumMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurfaceVariant,
  );
  static const bodyMedium = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: _ExploreColors.onSurface,
  );
  static const searchHint = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    color: Color(0x995C3F40),
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _ExploreColors.onSurfaceVariant,
  );
  static const cardTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurface,
  );
  static const technical = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ExploreColors.onSurface,
  );
  static const technicalPrimary = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 14,
    height: 18 / 14,
    letterSpacing: 0.28,
    fontWeight: FontWeight.w700,
    color: _ExploreColors.primary,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurfaceVariant,
  );
  static const verified = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.primary,
  );
  static const statusBadge = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: 0.4,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurface,
  );
  static const quota = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurface,
  );
  static const quotaMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 0.24,
    fontWeight: FontWeight.w600,
    color: _ExploreColors.onSurfaceVariant,
  );
}

class _ExploreShadows {
  const _ExploreShadows._();

  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
}
