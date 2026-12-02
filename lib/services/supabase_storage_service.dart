import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseStorageService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static const String _bucketName = 'draghub-storage';
  static final ImagePicker _picker = ImagePicker();

  /// Pilih gambar dari galeri dengan kompresi otomatis agar hemat kuota storage
  static Future<XFile?> pickImageFromGallery() async {
    return await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
    );
  }

  /// Unggah Bukti Transfer Pendaftaran Event -> return URL untuk field `paymentProofUrl`
  static Future<String> uploadPaymentProof({
    required XFile imageFile,
    required String registrationId,
  }) async {
    return _uploadImage(
      imageFile: imageFile,
      folder: 'payment_proofs',
      fileName: '${registrationId}_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  /// Unggah Poster Event (Sekretaris) -> return URL untuk field `imageUrl`
  static Future<String> uploadEventPoster({required XFile imageFile}) async {
    return _uploadImage(
      imageFile: imageFile,
      folder: 'event_posters',
      fileName: 'poster_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  /// Unggah foto profil user -> return URL untuk field `photoUrl`.
  static Future<String> uploadProfilePhoto({
    required XFile imageFile,
    required String userId,
  }) async {
    return _uploadImage(
      imageFile: imageFile,
      folder: 'profile_photos',
      fileName: 'profile_${userId}_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  static Future<String> uploadQrisImage({required Uint8List bytes}) async {
    return uploadBytes(
      bytes: bytes,
      folder: 'payment_config',
      fileName: 'qris_current',
    );
  }

  /// Upload bytes untuk layar yang sudah menggunakan ImagePicker.readAsBytes.
  static Future<String> uploadBytes({
    required Uint8List bytes,
    required String folder,
    required String fileName,
    String extension = 'jpg',
  }) async {
    validateImageBytes(bytes);
    final safeExtension = normalizedExtension(extension);
    final contentType = safeExtension == 'png' ? 'image/png' : 'image/jpeg';
    final path = buildStoragePath(
      folder: folder,
      fileName: fileName,
      extension: safeExtension,
    );
    await _supabase.storage
        .from(_bucketName)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return _supabase.storage.from(_bucketName).getPublicUrl(path);
  }

  /// Validates image data before any network/storage request is made.
  static void validateImageBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'Image cannot be empty.',
      );
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw ArgumentError.value(
        bytes.length,
        'bytes',
        'Image cannot exceed 5MB.',
      );
    }
  }

  /// Keeps storage paths predictable so repeated QRIS saves overwrite one
  /// object instead of creating timestamped duplicates.
  static String buildStoragePath({
    required String folder,
    required String fileName,
    String extension = 'jpg',
  }) {
    final safeFolder = folder.trim().replaceAll(RegExp(r'^/+|/+$'), '');
    final safeName = fileName.trim().replaceAll(
      RegExp(r'[^A-Za-z0-9._-]'),
      '_',
    );
    if (safeFolder.isEmpty || safeName.isEmpty) {
      throw ArgumentError('Storage folder and file name are required.');
    }
    return '$safeFolder/$safeName.${normalizedExtension(extension)}';
  }

  static String normalizedExtension(String extension) {
    return extension.toLowerCase() == 'png' ? 'png' : 'jpg';
  }

  static Future<String> _uploadImage({
    required XFile imageFile,
    required String folder,
    required String fileName,
  }) async {
    final Uint8List bytes = await imageFile.readAsBytes();
    final String ext = imageFile.name.split('.').last.toLowerCase();
    final String safeExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';
    final String contentType = safeExt == 'png'
        ? 'image/png'
        : (safeExt == 'webp' ? 'image/webp' : 'image/jpeg');

    final String filePath = '$folder/$fileName.$safeExt';

    await _supabase.storage
        .from(_bucketName)
        .uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

    // Mengambil Public URL siap simpan ke Firestore
    final String publicUrl = _supabase.storage
        .from(_bucketName)
        .getPublicUrl(filePath);

    return publicUrl;
  }
}
