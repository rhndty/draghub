import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/kas_model.dart';

/// Layanan Finansial & Kas Komunitas (Milik Dika / Bendahara)
/// Bertanggung jawab atas:
/// 1. Verifikasi Pembayaran Manual & Atomic Transaction (Terbitkan Nomor Balap + Update Kuota + Catat Kas)
/// 2. Penolakan Bukti Transfer dengan alasan wajib
/// 3. Pembayaran pendaftaran selalu diverifikasi dari bukti transfer manual.
/// 4. Pencatatan Mutasi Arus Kas (Uang Masuk / Keluar)
/// 5. Rekapitulasi Saldo Transparan bagi Panitia
class KasService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  KasService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _kasCollection =>
      _firestore.collection('kas_transactions');

  CollectionReference<Map<String, dynamic>> get _regCollection =>
      _firestore.collection('event_registrations');

  CollectionReference<Map<String, dynamic>> get _eventsCollection =>
      _firestore.collection('events');

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  /// Mendapatkan role user saat ini
  Future<String> getCurrentUserRole() async {
    final user = _auth.currentUser;
    if (user == null) return 'guest';
    final doc = await _usersCollection.doc(user.uid).get();
    if (!doc.exists) return 'anggota';
    return (doc.data()?['role'] ?? 'anggota').toString().toLowerCase();
  }

  /// Memeriksa apakah user saat ini termasuk panitia (berhak melihat buku kas)
  Future<bool> isPanitia() async {
    final role = await getCurrentUserRole();
    return [
      'bendahara',
      'ketua',
      'wakil',
      'sekretaris',
      'super_admin',
      'verifikator',
      'race_director',
      'race_control',
    ].contains(role);
  }

  /// --------------------------------------------------------------------------
  /// 1. VERIFIKASI PEMBAYARAN MANUAL (ATOMIC FIRESTORE TRANSACTION)
  /// Sesuai PRD v1.4: Cek event PUBLISHED, cek kuota, nomor urut lunas, catat kas
  /// --------------------------------------------------------------------------
  Future<int> verifyPaymentManual({
    required String registrationId,
    required String eventId,
    String? customNotes,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Bendahara harus login terlebih dahulu.');
    }

    final regRef = _regCollection.doc(registrationId);
    final eventRef = _eventsCollection.doc(eventId);
    final userRef = _usersCollection.doc(currentUser.uid);
    // Satu pendaftaran hanya boleh menghasilkan satu transaksi pemasukan.
    // ID deterministik mencegah duplikasi jika UI melakukan retry/re-submit.
    final kasRef = _kasCollection.doc('payment_$registrationId');

    return await _firestore.runTransaction<int>((transaction) async {
      // 1. Baca data event
      final eventSnapshot = await transaction.get(eventRef);
      final regSnapshot = await transaction.get(regRef);
      final userSnapshot = await transaction.get(userRef);
      final kasSnapshot = await transaction.get(kasRef);
      if (!eventSnapshot.exists) {
        throw Exception('Data event tidak ditemukan.');
      }
      if (!regSnapshot.exists) {
        throw Exception('Data pendaftaran tidak ditemukan.');
      }
      if (kasSnapshot.exists) {
        throw Exception(
          'Transaksi kas untuk pendaftaran ini sudah tercatat. Saldo tidak diubah lagi.',
        );
      }
      if (!userSnapshot.exists ||
          (userSnapshot.data()?['role'] ?? '').toString().toLowerCase() !=
              'bendahara') {
        throw Exception(
          'Verifikasi pembayaran hanya dapat dilakukan Bendahara.',
        );
      }
      final eventData = eventSnapshot.data()!;
      final eventStatus = (eventData['status'] ?? '').toString().toUpperCase();
      final quota = (eventData['quota'] as num?)?.toInt() ?? 0;
      final registeredCount =
          (eventData['registeredCount'] as num?)?.toInt() ?? 0;
      final eventTitle = eventData['title'] ?? 'Event Balap';
      final registrationFee =
          (eventData['registrationFee'] as num?)?.toInt() ?? 0;

      if (eventStatus != 'PUBLISHED') {
        throw Exception(
          'Pembayaran hanya dapat diverifikasi saat event PUBLISHED. Status saat ini: $eventStatus.',
        );
      }

      // Validasi kuota peserta
      if (quota <= 0 || registeredCount >= quota) {
        throw Exception(
          'Kuota event sudah penuh atau belum ditetapkan ($registeredCount/$quota). Pembayaran tidak dapat diverifikasi.',
        );
      }

      final regData = regSnapshot.data()!;
      final currentPaymentStatus = regData['paymentStatus'] ?? 'PENDING';
      final riderName = regData['riderName'] ?? 'Pembalap';
      if (regData['eventId'] != eventId) {
        throw Exception('Pendaftaran bukan bagian dari event ini.');
      }
      final proofUrl = Uri.tryParse(
        (regData['paymentProofUrl'] ?? '').toString(),
      );
      if (proofUrl == null ||
          proofUrl.scheme != 'https' ||
          !_isAllowedStorageHost(proofUrl.host)) {
        throw Exception(
          'Bukti transfer storage tidak valid atau belum diunggah.',
        );
      }

      if (currentPaymentStatus != 'PENDING') {
        throw Exception(
          'Hanya bukti pembayaran berstatus PENDING yang dapat diverifikasi.',
        );
      }

      // 3. Terbitkan nomor balap berurutan
      final int newStartNumber = registeredCount + 1;
      final String formattedStartNumber =
          '#${newStartNumber.toString().padLeft(3, '0')}';

      // 4. Update data pendaftaran
      transaction.update(regRef, {
        'paymentStatus': 'PAID',
        'assignedStartNumber': newStartNumber,
        'verifiedBy': currentUser.uid,
        'verifiedAt': FieldValue.serverTimestamp(),
        'paymentRejectionReason': null,
      });

      // 5. Update kuota terpakai pada event
      transaction.update(eventRef, {'registeredCount': newStartNumber});

      // 6. Catat otomatis ke buku kas komunitas (kas_transactions)
      transaction.set(kasRef, {
        'transactionId': kasRef.id,
        'title': 'Pendaftaran $eventTitle - $riderName ($formattedStartNumber)',
        'category': 'PENDAFTARAN_EVENT',
        'type': 'MASUK',
        'amount': registrationFee,
        'recordedBy': currentUser.uid,
        'recordedByName': userSnapshot.data()?['fullName'] ?? 'Bendahara',
        'transactionDate': FieldValue.serverTimestamp(),
        'paymentMethod': 'MANUAL_TRANSFER',
        'registrationId': registrationId,
        'eventId': eventId,
        'notes': customNotes ?? 'Verifikasi manual oleh Bendahara',
      });

      return newStartNumber;
    });
  }

  static bool _isAllowedStorageHost(String host) {
    final normalized = host.toLowerCase();
    return normalized.endsWith('supabase.co') ||
        normalized.endsWith('cloudinary.com');
  }

  /// --------------------------------------------------------------------------
  /// 2. TOLAK BUKTI BAYAR MANUAL
  /// Sesuai PRD v1.4: Wajib menyertakan alasan penolakan tertulis
  /// --------------------------------------------------------------------------
  Future<void> rejectPaymentManual({
    required String registrationId,
    required String rejectionReason,
    String? eventId,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Bendahara harus login terlebih dahulu.');
    }

    if (rejectionReason.trim().isEmpty) {
      throw Exception('Alasan penolakan bukti bayar wajib diisi.');
    }

    final regRef = _regCollection.doc(registrationId);
    await _firestore.runTransaction((transaction) async {
      final regSnapshot = await transaction.get(regRef);
      if (!regSnapshot.exists) {
        throw Exception('Data pendaftaran tidak ditemukan.');
      }
      final data = regSnapshot.data()!;
      final resolvedEventId = eventId ?? data['eventId']?.toString();
      if (resolvedEventId == null ||
          resolvedEventId.isEmpty ||
          data['eventId'] != resolvedEventId) {
        throw Exception('ID event tidak sesuai dengan pendaftaran.');
      }
      final eventRef = _eventsCollection.doc(resolvedEventId);
      final userRef = _usersCollection.doc(currentUser.uid);
      final eventSnapshot = await transaction.get(eventRef);
      final userSnapshot = await transaction.get(userRef);
      if (!userSnapshot.exists ||
          (userSnapshot.data()?['role'] ?? '').toString().toLowerCase() !=
              'bendahara') {
        throw Exception(
          'Penolakan pembayaran hanya dapat dilakukan Bendahara.',
        );
      }
      if (!eventSnapshot.exists ||
          eventSnapshot.data()?['status'] != 'PUBLISHED') {
        throw Exception('Bukti hanya dapat ditolak saat event PUBLISHED.');
      }
      if (data['paymentStatus'] != 'PENDING') {
        throw Exception('Hanya pendaftaran PENDING yang dapat ditolak.');
      }
      transaction.update(regRef, {
        'paymentStatus': 'REJECTED',
        'paymentRejectionReason': rejectionReason.trim(),
        'verifiedBy': currentUser.uid,
        'verifiedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// --------------------------------------------------------------------------
  /// 4. PENCATATAN MUTASI KAS MANUAL OLEH BENDAHARA (DIKA)
  /// Iuran Anggota, Sewa Sirkuit, Operasional, dsb.
  /// --------------------------------------------------------------------------
  Future<String> recordManualKasTransaction({
    required String title,
    required String category, // 'PENDAFTARAN_EVENT' | 'IURAN_ANGGOTA' | 'SEWA_SIRKUIT' | 'OPERASIONAL'
    required String type, // 'MASUK' | 'KELUAR'
    required int amount,
    String? notes,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Bendahara harus login terlebih dahulu.');
    }

    if (category == 'PENDAFTARAN_EVENT') {
      throw StateError(
        'Kas pendaftaran event dibuat otomatis saat pembayaran diverifikasi. '
        'Gunakan kategori lain untuk transaksi manual.',
      );
    }

    final userDoc = await _usersCollection.doc(currentUser.uid).get();
    final bendaharaName = userDoc.data()?['fullName'] ?? 'Dika Bendahara';

    final docRef = _kasCollection.doc();
    final kasModel = KasModel(
      transactionId: docRef.id,
      title: title.trim(),
      category: category,
      type: type.toUpperCase(),
      amount: amount,
      recordedBy: currentUser.uid,
      recordedByName: bendaharaName,
      transactionDate: DateTime.now(),
      paymentMethod: 'CASH',
      notes: notes?.trim(),
    );

    await docRef.set(kasModel.toFirestore());
    return docRef.id;
  }

  /// Menghapus transaksi kas manual (hanya jika ada kesalahan input)
  Future<void> deleteKasTransaction(String transactionId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Bendahara harus login terlebih dahulu.');
    }
    if (transactionId.trim().isEmpty) {
      throw Exception('ID transaksi tidak valid.');
    }
    await _kasCollection.doc(transactionId.trim()).delete();
  }

  /// --------------------------------------------------------------------------
  /// 5. STREAM DATA KAS & RINGKASAN SALDO
  /// --------------------------------------------------------------------------

  /// Stream daftar riwayat kas dengan opsi filter
  /// Sorting dan filtering dilakukan di memori aplikasi agar tidak memerlukan
  /// composite index Firestore yang sering menyebabkan kueri ditolak/crash.
  Stream<List<KasModel>> getKasTransactionsStream({
    String? category,
    String? type,
  }) {
    return _kasCollection.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => KasModel.fromFirestore(doc))
          .toList();

      // Urutkan dari yang paling baru ke terlama
      list.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));

      // Filter Kategori
      if (category != null && category != 'SEMUA') {
        list.retainWhere((item) => item.category == category);
      }

      // Filter Tipe (MASUK / KELUAR)
      if (type != null && type != 'SEMUA') {
        list.retainWhere((item) => item.type == type.toUpperCase());
      }

      return list;
    });
  }

  /// Stream ringkasan finansial (Total Saldo, Total Masuk, Total Keluar)
  Stream<Map<String, dynamic>> getFinancialSummaryStream() {
    return _kasCollection.snapshots().map((snapshot) {
      int totalMasuk = 0;
      int totalKeluar = 0;
      int count = snapshot.docs.length;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num?)?.toInt() ?? 0;
        final type = (data['type'] ?? 'MASUK').toString().toUpperCase();

        if (type == 'MASUK') {
          totalMasuk += amount;
        } else if (type == 'KELUAR') {
          totalKeluar += amount;
        }
      }

      final int saldoBersih = totalMasuk - totalKeluar;

      return {
        'totalSaldo': saldoBersih,
        'totalMasuk': totalMasuk,
        'totalKeluar': totalKeluar,
        'transactionCount': count,
      };
    });
  }

  /// --------------------------------------------------------------------------
  /// 6. STREAM VERIFIKASI PENDAFTARAN
  /// --------------------------------------------------------------------------

  /// Stream pendaftaran berdasarkan status pembayaran
  Stream<List<Map<String, dynamic>>> getRegistrationsByPaymentStatusStream(
    String paymentStatus,
  ) {
    return _regCollection
        .where('paymentStatus', isEqualTo: paymentStatus)
        .snapshots()
        .asyncMap((snapshot) async {
          final registrations = snapshot.docs.map((doc) {
            final data = doc.data();
            data['registrationId'] = doc.id;
            return data;
          }).toList();

          // registrationFee lives on the event document, not on each
          // event_registration. Enrich the verification queue so the
          // treasurer never sees an incorrect Rp0 fallback.
          final eventIds = registrations
              .map((registration) => registration['eventId']?.toString())
              .whereType<String>()
              .where((eventId) => eventId.isNotEmpty)
              .toSet();

          final eventSnapshots = await Future.wait(
            eventIds.map((eventId) => _eventsCollection.doc(eventId).get()),
          );
          final eventDataById = <String, Map<String, dynamic>>{};
          for (final eventSnapshot in eventSnapshots) {
            final data = eventSnapshot.data();
            if (eventSnapshot.exists && data != null) {
              eventDataById[eventSnapshot.id] = data;
            }
          }

          final userIds = registrations
              .map((item) => item['userId']?.toString())
              .whereType<String>()
              .where((id) => id.isNotEmpty)
              .toSet();
          final userSnapshots = await Future.wait(
            userIds.map((userId) => _usersCollection.doc(userId).get()),
          );
          final fullNameByUserId = <String, String>{};
          for (final userSnapshot in userSnapshots) {
            final fullName = userSnapshot
                .data()?['fullName']
                ?.toString()
                .trim();
            if (userSnapshot.exists &&
                fullName != null &&
                fullName.isNotEmpty) {
              fullNameByUserId[userSnapshot.id] = fullName;
            }
          }

          return registrations.map((registration) {
            final eventId = registration['eventId']?.toString() ?? '';
            final eventData = eventDataById[eventId];
            final storedName = registration['riderName']?.toString().trim();
            final userId = registration['userId']?.toString() ?? '';
            final profileName = fullNameByUserId[userId];
            final memberName =
                storedName == null ||
                    storedName.isEmpty ||
                    storedName.toLowerCase() == 'pembalap'
                ? profileName ?? storedName ?? 'Anggota'
                : storedName;
            return <String, dynamic>{
              ...registration,
              'memberName': memberName,
              'eventTitle': eventData?['title'] ?? 'Event tidak ditemukan',
              'eventLocation': eventData?['location'] ?? '-',
              'eventStatus': eventData?['status'] ?? 'UNKNOWN',
              'registrationFee': (eventData?['registrationFee'] as num?)
                  ?.toInt(),
            };
          }).toList();
        });
  }

  /// Stream seluruh pendaftaran untuk tab pembayaran
  Stream<List<Map<String, dynamic>>> getAllRegistrationsStream() {
    return _regCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['registrationId'] = doc.id;
        return data;
      }).toList();
    });
  }
}
