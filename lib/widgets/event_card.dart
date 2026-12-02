import 'package:flutter/material.dart';

import '../models/event_model.dart';
import '../theme/app_theme.dart';

/// Horizontal event summary matching the Rider home card from Stitch.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    this.onTap,
    this.actionButtonText,
    this.onActionButtonPressed,
  });

  final EventModel event;
  final VoidCallback? onTap;
  final String? actionButtonText;
  final VoidCallback? onActionButtonPressed;

  static const _surface = Color(0xFFFFFFFF);
  static const _surfaceLow = Color(0xFFF0F3FF);
  static const _primary = Color(0xFFE11D48);
  static const _primaryFixed = Color(0xFFFFDADA);
  static const _onPrimaryFixed = Color(0xFF40000C);
  static const _onSurface = Color(0xFF111C2D);
  static const _onSurfaceVariant = Color(0xFF5C3F40);

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatCurrency(int amount) {
    final digits = amount.toString();
    return 'Rp ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  }

  String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final classText = event.className.trim().isNotEmpty
        ? event.className
        : event.vehicleType == 'MATIC'
        ? 'Matic s.d ${_number(event.maxPistonDiameterMm)} mm • Braket ${_number(event.bracketSeconds)}'
        : 'Kopling s.d ${_number(event.maxPistonDiameterMm)} mm • Braket ${_number(event.bracketSeconds)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.all(Radius.circular(12)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          // SliverList gives its children an unbounded height. Stretching a
          // Row across that axis therefore requests an infinite height and
          // breaks layout on web/desktop. The fixed 96px poster and the
          // content column naturally determine the card height instead.
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EventImage(imageUrl: event.imageUrl),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTheme.displayFont,
                          fontSize: 16,
                          height: 24 / 16,
                          fontWeight: FontWeight.w600,
                          color: _onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            size: 14,
                            color: _onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${_formatDate(event.eventDate)} • ${event.location}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTheme.bodyFont,
                                fontSize: 12,
                                height: 16 / 12,
                                color: _onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: event.vehicleType == 'MATIC'
                              ? _primaryFixed
                              : _surfaceLow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          classText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTheme.displayFont,
                            fontSize: 14,
                            height: 18 / 14,
                            letterSpacing: 0.28,
                            fontWeight: FontWeight.w700,
                            color: event.vehicleType == 'MATIC'
                                ? _onPrimaryFixed
                                : _onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatCurrency(event.registrationFee),
                          style: const TextStyle(
                            fontFamily: AppTheme.displayFont,
                            fontSize: 14,
                            height: 18 / 14,
                            letterSpacing: 0.28,
                            fontWeight: FontWeight.w700,
                            color: _primary,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Sisa ', style: _smallLabel),
                            Text(
                              '${event.remainingQuota}/${event.quota}',
                              style: const TextStyle(
                                fontFamily: AppTheme.displayFont,
                                fontSize: 14,
                                height: 18 / 14,
                                letterSpacing: 0.28,
                                fontWeight: FontWeight.w700,
                                color: _onSurface,
                              ),
                            ),
                            const Text(' Slot', style: _smallLabel),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (actionButtonText != null &&
                      onActionButtonPressed != null) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: onActionButtonPressed,
                        child: Text(actionButtonText!),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventImage extends StatelessWidget {
  const _EventImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: EventCard._surfaceLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(
        Icons.sports_motorsports,
        size: 36,
        color: EventCard._onSurfaceVariant,
      ),
    );

    if (imageUrl.trim().isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

const _smallLabel = TextStyle(
  fontFamily: AppTheme.bodyFont,
  fontSize: 10,
  height: 14 / 10,
  letterSpacing: 0.4,
  fontWeight: FontWeight.w600,
  color: EventCard._onSurfaceVariant,
);
