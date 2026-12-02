import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

/// Layanan Inspeksi Scrutineering Mesin Sebelum Balap (Milik Alfa / Sekretaris)
/// Sesuai PRD v1.4: Piston <= batas -> PASSED. Piston > batas -> DISQUALIFIED (alasan wajib, tanpa toleransi).
class ScrutService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  ScrutService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _regCollection =>
      _firestore.collection('event_registrations');

  CollectionReference<Map<String, dynamic>> get _eventsCollection =>
      _firestore.collection('events');

  /// Stream peserta yang berhak discrutineering:
  /// Yaitu yang sudah LUNAS (PAID) dan sudah HADIR (PRESENT) di paddock
  Stream<List<Map<String, dynamic>>> getScrutQueueStream(String eventId) {
    return _eventsCollection.doc(eventId).snapshots().asyncMap((
      eventSnapshot,
    ) async {
      if (!eventSnapshot.exists ||
          eventSnapshot.data()?['status'] != 'ONGOING') {
        return <Map<String, dynamic>>[];
      }
      final snapshot = await _regCollection
          .where('eventId', isEqualTo: eventId)
          .where('paymentStatus', isEqualTo: 'PAID')
          .where('attendanceStatus', isEqualTo: 'PRESENT')
          .get();
      final registrations = snapshot.docs.map((doc) {
        final data = doc.data();
        data['registrationId'] = doc.id;
        return data;
      }).toList();

      final userIds = registrations
          .map((data) => data['userId']?.toString())
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toSet();
      final users = await Future.wait(
        userIds.map(
          (userId) => _firestore.collection('users').doc(userId).get(),
        ),
      );
      final names = <String, String>{};
      for (final user in users) {
        final name = user.data()?['fullName']?.toString().trim();
        if (user.exists && name != null && name.isNotEmpty) {
          names[user.id] = name;
        }
      }

      return registrations.map((data) {
        final storedName = data['riderName']?.toString().trim();
        final profileName = names[data['userId']?.toString() ?? ''];
        final memberName =
            storedName == null ||
                storedName.isEmpty ||
                storedName.toLowerCase() == 'pembalap'
            ? profileName ?? storedName ?? 'Anggota'
            : storedName;
        return {...data, 'memberName': memberName};
      }).toList();
    });
  }

  /// Memproses hasil pengukuran piston jangka sorong:
  /// - Lolos jika measuredPistonMm <= maxPistonDiameterMm
  /// - Diskualifikasi jika measuredPistonMm > maxPistonDiameterMm (wajib menyertakan alasan)
  Future<void> submitScrutResult({
    required String registrationId,
    required double measuredPistonMm,
    required double maxPistonDiameterMm,
    String? disqualificationReason,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Petugas scrutineering harus login.');
    }

    if (!measuredPistonMm.isFinite ||
        measuredPistonMm < 0 ||
        !maxPistonDiameterMm.isFinite ||
        maxPistonDiameterMm <= 0) {
      throw ArgumentError('Ukuran piston harus berupa angka yang valid.');
    }

    final docRef = _regCollection.doc(registrationId);
    final doc = await docRef.get();
    if (!doc.exists) {
      throw Exception('Data pendaftaran tidak ditemukan.');
    }

    final data = doc.data()!;
    final eventId = data['eventId']?.toString();
    if (eventId == null || eventId.isEmpty) {
      throw Exception('Event pendaftaran tidak valid.');
    }
    final eventDoc = await _eventsCollection.doc(eventId).get();
    if (!eventDoc.exists || eventDoc.data()?['status'] != 'ONGOING') {
      throw Exception('Scrutineering hanya aktif saat event ONGOING.');
    }
    if (data['paymentStatus'] != 'PAID' ||
        data['attendanceStatus'] != 'PRESENT') {
      throw Exception(
        'Scrutineering hanya berlaku untuk peserta PAID yang sudah hadir.',
      );
    }

    final eventData = eventDoc.data()!;
    final eventLimit = (eventData['maxPistonDiameterMm'] as num?)?.toDouble();
    if (eventLimit == null || eventLimit <= 0) {
      throw Exception('Batas piston event tidak valid.');
    }
    if ((maxPistonDiameterMm - eventLimit).abs() > 0.000001) {
      throw Exception(
        'Batas piston harus mengikuti regulasi event dari Firestore.',
      );
    }
    final bool isPassed = measuredPistonMm <= eventLimit;
    if (!isPassed &&
        (disqualificationReason == null ||
            disqualificationReason.trim().isEmpty)) {
      throw Exception(
        'Alasan diskualifikasi wajib diisi untuk motor overspec.',
      );
    }

    final roleDoc = await _firestore
        .collection('users')
        .doc(currentUser.uid)
        .get();
    final role = UserRole.fromValue((roleDoc.data()?['role'] ?? '').toString());
    final isReScrut = data['scrutineeringStatus'] == 'DISQUALIFIED';
    if (isReScrut &&
        role != UserRole.president &&
        role != UserRole.vicePresident) {
      throw Exception('Scrut ulang hanya dapat dilakukan Ketua atau Wakil.');
    }
    if (isReScrut && data['scrutineeredBy'] == currentUser.uid) {
      throw Exception(
        'Scrut ulang harus dilakukan petugas yang berbeda dari pemeriksaan pertama.',
      );
    }
    if (!isReScrut &&
        role != UserRole.secretary &&
        role != UserRole.president &&
        role != UserRole.vicePresident) {
      throw Exception(
        'Input scrutineering hanya dapat dilakukan petugas berwenang.',
      );
    }

    final historyItem = {
      'timestamp': Timestamp.now(),
      'officerUid': currentUser.uid,
      'measuredPistonMm': measuredPistonMm,
      'status': isPassed ? 'PASSED' : 'DISQUALIFIED',
      'reason': isPassed ? null : disqualificationReason!.trim(),
    };

    await docRef.update({
      'measuredPistonMm': measuredPistonMm,
      'scrutineeringStatus': isPassed ? 'PASSED' : 'DISQUALIFIED',
      'disqualificationReason': isPassed
          ? null
          : disqualificationReason!.trim(),
      'scrutineeredBy': currentUser.uid,
      'scrutineeredAt': FieldValue.serverTimestamp(),
      'scrutineeringHistory': FieldValue.arrayUnion([historyItem]),
    });
  }
}
