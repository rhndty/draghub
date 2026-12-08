import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/payment_config_model.dart';
import '../models/user_model.dart';

class PaymentConfigService {
  PaymentConfigService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>> get _ref =>
      _firestore.collection('community_settings').doc('payment_config');

  Stream<PaymentConfigModel> getConfigStream() =>
      _ref.snapshots().map(PaymentConfigModel.fromFirestore);

  Future<void> saveConfig(PaymentConfigModel config) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sesi Bendahara tidak ditemukan.');
    final user = await _firestore.collection('users').doc(uid).get();
    final role = UserRole.fromValue((user.data()?['role'] ?? '').toString());
    if (role != UserRole.treasurer) {
      throw StateError(
        'Hanya Bendahara yang dapat mengubah konfigurasi pembayaran.',
      );
    }
    if (config.virtualAccount.trim().isEmpty) {
      throw ArgumentError('Nomor Virtual Account wajib diisi.');
    }
    await _ref.set(config.toFirestore(updatedBy: uid), SetOptions(merge: true));
  }
}
