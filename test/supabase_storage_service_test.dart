import 'dart:typed_data';

import 'package:draghub/models/payment_config_model.dart';
import 'package:draghub/services/supabase_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SupabaseStorageService upload validation', () {
    test('rejects empty image data before upload', () {
      expect(
        () => SupabaseStorageService.validateImageBytes(Uint8List(0)),
        throwsArgumentError,
      );
    });

    test('rejects images larger than 5MB', () {
      expect(
        () => SupabaseStorageService.validateImageBytes(
          Uint8List(5 * 1024 * 1024 + 1),
        ),
        throwsArgumentError,
      );
    });

    test('normalizes storage extensions', () {
      expect(SupabaseStorageService.normalizedExtension('PNG'), 'png');
      expect(SupabaseStorageService.normalizedExtension('jpeg'), 'jpg');
      expect(SupabaseStorageService.normalizedExtension('webp'), 'jpg');
    });

    test('builds a deterministic QRIS path', () {
      expect(
        SupabaseStorageService.buildStoragePath(
          folder: 'payment_config',
          fileName: 'qris_current',
        ),
        'payment_config/qris_current.jpg',
      );
      expect(
        SupabaseStorageService.buildStoragePath(
          folder: '/payment_config/',
          fileName: 'qris current',
          extension: 'png',
        ),
        'payment_config/qris_current.png',
      );
    });
  });

  test('payment config preserves QRIS URL and VA fields', () {
    const config = PaymentConfigModel(
      bankName: 'BCA',
      virtualAccount: '883019284412',
      accountName: 'Bendahara DragHub',
      qrisImageUrl: 'https://example.supabase.co/qris.png',
    );
    expect(config.virtualAccount, '883019284412');
    expect(config.qrisImageUrl, contains('supabase.co'));
    expect(
      config.toFirestore(updatedBy: 'treasurer-1')['updatedBy'],
      'treasurer-1',
    );
  });
}
