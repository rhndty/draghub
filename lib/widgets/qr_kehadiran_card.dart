import 'package:flutter/material.dart';

import '../models/event_registration_model.dart';
import '../theme/app_colors.dart';
import 'pit_pass_qr_card.dart';

/// Compatibility wrapper retained for current screen call sites.
class QrKehadiranCard extends StatelessWidget {
  const QrKehadiranCard({
    super.key,
    required this.registration,
    this.eventTitle,
  });

  final EventRegistrationModel registration;
  final String? eventTitle;

  @override
  Widget build(BuildContext context) => PitPassQrCard(
    registration: registration,
    eventTitle: eventTitle,
    qrBuilder: (context, data) => Image.network(
      'https://api.qrserver.com/v1/create-qr-code/?size=180x180&data=${Uri.encodeComponent(data)}',
      width: 176,
      height: 176,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox(
        width: 176,
        height: 176,
        child: Center(
          child: Icon(Icons.qr_code_2, size: 96, color: AppColors.primary),
        ),
      ),
    ),
  );
}
