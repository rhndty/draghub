import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';

/// Layanan Verifikasi Kehadiran QR & Absensi Paddock (Milik Alfa / Sekretaris)
/// Sesuai PRD v1.4: Hanya peserta lunas yang bisa hadir, dan ada aksi "Tutup Verifikasi Kehadiran".
class AttendanceService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AttendanceService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _regCollection =>
      _firestore.collection('event_registrations');

  CollectionReference<Map<String, dynamic>> get _eventsCollection =>
      _firestore.collection('events');

  /// Stream daftar peserta lunas untuk event tertentu
  Stream<List<Map<String, dynamic>>> getPaidRegistrationsStream(
    String eventId,
  ) {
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
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['registrationId'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Mengambil detail tiket untuk ditampilkan setelah QR/barcode dipindai.
  /// Data registrasi digabung dengan data event agar petugas dapat
  /// memverifikasi rider, kendaraan, nomor start, dan event sebelum check-in.
  Future<Map<String, dynamic>> getRegistrationScanDetails(
    String registrationId,
  ) async {
    final registrationDoc = await _regCollection.doc(registrationId).get();
    if (!registrationDoc.exists || registrationDoc.data() == null) {
      throw Exception('Data tiket/pendaftaran tidak ditemukan.');
    }

    final registration = registrationDoc.data()!;
    final eventId = registration['eventId']?.toString();
    if (eventId == null || eventId.isEmpty) {
      throw Exception('Event pada tiket tidak valid.');
    }

    final eventDoc = await _eventsCollection.doc(eventId).get();
    if (!eventDoc.exists || eventDoc.data() == null) {
      throw Exception('Event pada tiket tidak ditemukan.');
    }

    return {
      ...registration,
      'registrationId': registrationDoc.id,
      'eventTitle': eventDoc.data()!['title'] ?? 'Event DragHub',
      'eventLocation': eventDoc.data()!['location'] ?? '-',
      'eventStatus': eventDoc.data()!['status'] ?? '-',
    };
  }

  /// Verifikasi kehadiran rider setelah scan QR Code
  Future<void> checkInRider(String registrationId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Petugas harus login terlebih dahulu.');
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

    await _requireAttendanceRole(currentUser.uid);
    final eventDoc = await _eventsCollection.doc(eventId).get();
    if (!eventDoc.exists || eventDoc.data()?['status'] != 'ONGOING') {
      throw Exception('Scan QR hanya aktif saat event berstatus ONGOING.');
    }
    if (eventDoc.data()?['attendanceClosedAt'] != null) {
      throw Exception('Verifikasi kehadiran untuk event ini sudah ditutup.');
    }
    if (data['paymentStatus'] != 'PAID') {
      throw Exception('Pembalap belum menyelesaikan pembayaran pendaftaran.');
    }

    if (data['attendanceStatus'] == 'PRESENT') {
      throw Exception('Pembalap sudah tercatat HADIR sebelumnya.');
    }

    if (data['attendanceStatus'] == 'ABSENT') {
      throw Exception(
        'Pendaftaran pembalap telah dicoret karena kehadiran sudah ditutup.',
      );
    }

    await _firestore.runTransaction((transaction) async {
      final latest = await transaction.get(docRef);
      final latestData = latest.data();
      if (!latest.exists || latestData == null) {
        throw Exception('Data pendaftaran tidak ditemukan.');
      }
      if (latestData['attendanceStatus'] == 'PRESENT') {
        throw Exception('Pembalap sudah tercatat HADIR sebelumnya.');
      }
      if (latestData['attendanceStatus'] == 'ABSENT') {
        throw Exception(
          'Pendaftaran pembalap telah dicoret karena kehadiran sudah ditutup.',
        );
      }
      transaction.update(docRef, {
        'attendanceStatus': 'PRESENT',
        'attendanceCheckedBy': currentUser.uid,
        'attendanceCheckedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Aksi "Tutup Verifikasi Kehadiran" (PRD v1.4):
  /// Peserta lunas yang belum hadir (PENDING) otomatis diubah menjadi ABSENT (dicoret).
  /// Menandai field `attendanceClosedAt` pada dokumen event.
  Future<int> closeAttendance(String eventId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('Petugas harus login.');
    }

    final eventRef = _eventsCollection.doc(eventId);
    final eventDoc = await eventRef.get();
    if (!eventDoc.exists || eventDoc.data()?['status'] != 'ONGOING') {
      throw Exception(
        'Verifikasi kehadiran hanya dapat ditutup saat event ONGOING.',
      );
    }

    await _requireAttendanceRole(currentUser.uid);
    if (eventDoc.data()?['attendanceClosedAt'] != null) {
      throw Exception('Verifikasi kehadiran event ini sudah ditutup.');
    }

    // Ambil peserta lunas yang belum hadir
    final query = await _regCollection
        .where('eventId', isEqualTo: eventId)
        .where('paymentStatus', isEqualTo: 'PAID')
        .where('attendanceStatus', isEqualTo: 'PENDING')
        .get();

    return _firestore.runTransaction<int>((transaction) async {
      final latestEvent = await transaction.get(eventRef);
      if (!latestEvent.exists || latestEvent.data()?['status'] != 'ONGOING') {
        throw Exception(
          'Verifikasi kehadiran hanya dapat ditutup saat event ONGOING.',
        );
      }
      if (latestEvent.data()?['attendanceClosedAt'] != null) {
        throw Exception('Verifikasi kehadiran event ini sudah ditutup.');
      }

      final pendingDocs = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final candidate in query.docs) {
        final latest = await transaction.get(candidate.reference);
        if (latest.exists &&
            latest.data()?['paymentStatus'] == 'PAID' &&
            latest.data()?['attendanceStatus'] == 'PENDING') {
          pendingDocs.add(latest);
        }
      }
      for (final pending in pendingDocs) {
        transaction.update(pending.reference, {
          'attendanceStatus': 'ABSENT',
          'attendanceCheckedBy': currentUser.uid,
          'attendanceCheckedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.update(eventRef, {
        'attendanceClosedAt': FieldValue.serverTimestamp(),
      });
      return pendingDocs.length;
    });
  }

  Future<void> _requireAttendanceRole(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    final role = UserRole.fromValue(
      (snapshot.data()?['role'] ?? '').toString(),
    );
    if (role != UserRole.secretary &&
        role != UserRole.president &&
        role != UserRole.vicePresident) {
      throw Exception(
        'Aksi kehadiran hanya dapat dilakukan Sekretaris, Ketua, atau Wakil.',
      );
    }
  }
}
