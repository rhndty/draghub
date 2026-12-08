import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentConfigModel {
  const PaymentConfigModel({
    this.bankName = 'BCA',
    this.virtualAccount = '',
    this.accountName = 'Bendahara DragHub Indonesia',
    this.qrisImageUrl,
  });

  final String bankName;
  final String virtualAccount;
  final String accountName;
  final String? qrisImageUrl;

  factory PaymentConfigModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    return PaymentConfigModel(
      bankName: (data['bankName'] ?? 'BCA').toString(),
      virtualAccount: (data['virtualAccount'] ?? '').toString(),
      accountName: (data['accountName'] ?? 'Bendahara DragHub Indonesia')
          .toString(),
      qrisImageUrl: data['qrisImageUrl']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore({required String updatedBy}) => {
    'bankName': bankName.trim(),
    'virtualAccount': virtualAccount.trim(),
    'accountName': accountName.trim(),
    'qrisImageUrl': qrisImageUrl,
    'updatedBy': updatedBy,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
