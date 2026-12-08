import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/payment_config_model.dart';
import '../../../services/payment_config_service.dart';
import '../../../services/supabase_storage_service.dart';

class PaymentConfigScreen extends StatefulWidget {
  const PaymentConfigScreen({super.key});

  @override
  State<PaymentConfigScreen> createState() => _PaymentConfigScreenState();
}

class _PaymentConfigScreenState extends State<PaymentConfigScreen> {
  final _service = PaymentConfigService();
  final _bank = TextEditingController();
  final _va = TextEditingController();
  final _account = TextEditingController();
  Uint8List? _qrisBytes;
  String? _qrisUrl;
  bool _saving = false;
  String? _loadedSignature;

  @override
  void dispose() {
    _bank.dispose();
    _va.dispose();
    _account.dispose();
    super.dispose();
  }

  Future<void> _pickQris() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 95,
      maxWidth: 1600,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      _message('Gambar QRIS maksimal 5MB.', error: true);
      return;
    }
    if (mounted) setState(() => _qrisBytes = bytes);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final pendingQris = _qrisBytes;
      if (pendingQris != null) {
        final uploadedUrl = await SupabaseStorageService.uploadQrisImage(
          bytes: pendingQris,
        );
        _qrisUrl = uploadedUrl;
      }
      await _service.saveConfig(
        PaymentConfigModel(
          bankName: _bank.text,
          virtualAccount: _va.text,
          accountName: _account.text,
          qrisImageUrl: _qrisUrl,
        ),
      );
      if (pendingQris != null && mounted) {
        setState(() => _qrisBytes = null);
      }
      _message('Konfigurasi pembayaran berhasil disimpan.');
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<PaymentConfigModel>(
    stream: _service.getConfigStream(),
    builder: (context, snapshot) {
      final config = snapshot.data ?? const PaymentConfigModel();
      final signature =
          '${config.bankName}|${config.virtualAccount}|${config.accountName}|${config.qrisImageUrl}';
      if (_loadedSignature != signature && !_saving) {
        _bank.text = config.bankName;
        _va.text = config.virtualAccount;
        _account.text = config.accountName;
        _qrisUrl = config.qrisImageUrl;
        _loadedSignature = signature;
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          const Text(
            'KONFIGURASI PEMBAYARAN',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          const Text(
            'Edit Virtual Account dan QRIS yang ditampilkan kepada rider.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _bank,
            decoration: const InputDecoration(
              labelText: 'Nama Bank',
              prefixIcon: Icon(Icons.account_balance_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _va,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Nomor Virtual Account',
              prefixIcon: Icon(Icons.numbers),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _account,
            decoration: const InputDecoration(
              labelText: 'Nama Pemilik Rekening',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _saving ? null : _pickQris,
            icon: const Icon(Icons.upload_file),
            label: const Text('Unggah / Ganti QRIS'),
          ),
          const SizedBox(height: 10),
          if (_qrisBytes != null)
            Image.memory(_qrisBytes!, height: 220, fit: BoxFit.contain)
          else if (_qrisUrl != null && _qrisUrl!.isNotEmpty)
            Image.network(_qrisUrl!, height: 220, fit: BoxFit.contain)
          else
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('QRIS belum diunggah.', textAlign: TextAlign.center),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Menyimpan...' : 'Simpan Konfigurasi'),
          ),
        ],
      );
    },
  );
}
