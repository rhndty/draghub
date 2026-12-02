import 'package:flutter/material.dart';

import '../../../models/kas_model.dart';
import '../../../services/kas_service.dart';
import '../../../theme/app_theme.dart';

class TabKasView extends StatefulWidget {
  const TabKasView({super.key});
  @override
  State<TabKasView> createState() => _TabKasViewState();
}

class _TabKasViewState extends State<TabKasView> {
  final _service = KasService();
  String _category = 'SEMUA';
  String _type = 'SEMUA';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const _FinanceContextHeader(),
        const SizedBox(height: 16),
        StreamBuilder<Map<String, dynamic>>(
          stream: _service.getFinancialSummaryStream(),
          builder: (context, snapshot) {
            final data = snapshot.data ?? const <String, dynamic>{};
            return _CashSummary(
              saldo: (data['totalSaldo'] as num?)?.toInt() ?? 0,
              masuk: (data['totalMasuk'] as num?)?.toInt() ?? 0,
              keluar: (data['totalKeluar'] as num?)?.toInt() ?? 0,
              onManual: _openManualForm,
            );
          },
        ),
        const SizedBox(height: 16),
        _FilterTabs(
          category: _category,
          type: _type,
          onCategoryChanged: (value) => setState(() => _category = value),
          onTypeChanged: (value) => setState(() => _type = value),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<KasModel>>(
          stream: _service.getKasTransactionsStream(
            category: _category,
            type: _type,
          ),
          builder: (context, snapshot) {
            final transactions = snapshot.data ?? const <KasModel>[];
            if (transactions.isEmpty) {
              return const _EmptyTransactions();
            }
            return Column(
              children: transactions
                  .map(
                    (transaction) => _TransactionCard(transaction: transaction),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Future<void> _openManualForm() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final notes = TextEditingController();
    String type = 'MASUK';
    String category = 'OPERASIONAL';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _FinanceColors.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            20,
            16,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Catat Kas Manual', style: _FinanceText.modalTitle),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'MASUK', label: Text('Kas Masuk')),
                    ButtonSegment(value: 'KELUAR', label: Text('Kas Keluar')),
                  ],
                  selected: {type},
                  onSelectionChanged: (value) =>
                      setModal(() => type = value.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Transaksi (Rp)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan / Deskripsi',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(
                    labelText: 'Alokasi Pos Kas',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'PENDAFTARAN_EVENT',
                      child: Text('Pendaftaran Event'),
                    ),
                    DropdownMenuItem(
                      value: 'IURAN_ANGGOTA',
                      child: Text('Iuran Anggota'),
                    ),
                    DropdownMenuItem(
                      value: 'OPERASIONAL',
                      child: Text('Operasional Balap'),
                    ),
                    DropdownMenuItem(
                      value: 'SEWA_SIRKUIT',
                      child: Text('Sewa Sirkuit'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setModal(() => category = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notes,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Catatan'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final nominal = int.tryParse(amount.text.trim());
                          if (title.text.trim().isEmpty ||
                              nominal == null ||
                              nominal <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Lengkapi nominal dan keterangan transaksi.',
                                ),
                              ),
                            );
                            return;
                          }
                          try {
                            await _service.recordManualKasTransaction(
                              title: title.text.trim(),
                              category: category,
                              type: type,
                              amount: nominal,
                              notes: notes.text.trim(),
                            );
                            if (sheetContext.mounted) {
                              Navigator.pop(sheetContext);
                            }
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.toString())),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.save),
                        label: const Text('Simpan Pembukuan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    title.dispose();
    amount.dispose();
    notes.dispose();
  }
}

class _FinanceContextHeader extends StatelessWidget {
  const _FinanceContextHeader();
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: const [
      Row(
        children: [
          Icon(Icons.verified_user, size: 20, color: _FinanceColors.primary),
          SizedBox(width: 6),
          Text(
            'STANDARDISASI FINANSIAL MOTORSPORT',
            style: _FinanceText.overline,
          ),
        ],
      ),
      SizedBox(height: 4),
      Text(
        'Buku Kas & Laporan Finansial Resmi IMI 2025',
        style: _FinanceText.pageTitle,
      ),
      SizedBox(height: 4),
      Text(
        'Manajemen likuiditas kas operasional, rekonsiliasi registrasi rider, dan alokasi sirkuit transparan.',
        style: _FinanceText.bodySmall,
      ),
    ],
  );
}

class _CashSummary extends StatelessWidget {
  const _CashSummary({
    required this.saldo,
    required this.masuk,
    required this.keluar,
    required this.onManual,
  });
  final int saldo;
  final int masuk;
  final int keluar;
  final VoidCallback onManual;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: const BoxDecoration(
      color: _FinanceColors.surface,
      borderRadius: BorderRadius.all(Radius.circular(12)),
      boxShadow: [_FinanceShadows.card],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'TOTAL SALDO KAS KOMUNITAS',
                style: _FinanceText.overline,
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _FinanceColors.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.account_balance,
                color: _FinanceColors.primary,
              ),
            ),
          ],
        ),
        Text(_rupiah(saldo), style: _FinanceText.balance),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _CashMetric(
                label: 'Pemasukan Bulan Ini',
                value: '+${_rupiah(masuk)}',
                color: _FinanceColors.tertiary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CashMetric(
                label: 'Pengeluaran Bulan Ini',
                value: '-${_rupiah(keluar)}',
                color: _FinanceColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onManual,
            icon: const Icon(Icons.add_circle),
            label: const Text('+ Catat Kas Manual'),
          ),
        ),
      ],
    ),
  );
}

class _CashMetric extends StatelessWidget {
  const _CashMetric({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label, value;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _FinanceColors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _FinanceText.smallMuted),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _FinanceText.metric.copyWith(color: color),
        ),
      ],
    ),
  );
}

class _FilterTabs extends StatelessWidget {
  const _FilterTabs({
    required this.category,
    required this.type,
    required this.onCategoryChanged,
    required this.onTypeChanged,
  });
  final String category, type;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onTypeChanged;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: const [
          Text('Buku Kas Mutasi', style: _FinanceText.sectionTitle),
          Text('Update Otomatis Gateway', style: _FinanceText.smallMuted),
        ],
      ),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterChip(
              label: 'Semua',
              selected: category == 'SEMUA',
              onTap: () => onCategoryChanged('SEMUA'),
            ),
            _FilterChip(
              label: 'Pendaftaran',
              selected: category == 'PENDAFTARAN_EVENT',
              onTap: () => onCategoryChanged('PENDAFTARAN_EVENT'),
            ),
            _FilterChip(
              label: 'Iuran',
              selected: category == 'IURAN_ANGGOTA',
              onTap: () => onCategoryChanged('IURAN_ANGGOTA'),
            ),
            _FilterChip(
              label: 'Operasional',
              selected: category == 'OPERASIONAL',
              onTap: () => onCategoryChanged('OPERASIONAL'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FilterChip(
              label: 'Semua Tipe',
              selected: type == 'SEMUA',
              onTap: () => onTypeChanged('SEMUA'),
            ),
            _FilterChip(
              label: 'Pemasukan',
              selected: type == 'MASUK',
              onTap: () => onTypeChanged('MASUK'),
            ),
            _FilterChip(
              label: 'Pengeluaran',
              selected: type == 'KELUAR',
              onTap: () => onTypeChanged('KELUAR'),
            ),
          ],
        ),
      ),
    ],
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? _FinanceColors.primaryContainer
              : _FinanceColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [_FinanceShadows.small],
        ),
        child: Text(
          label,
          style: _FinanceText.filter.copyWith(
            color: selected ? Colors.white : _FinanceColors.onSurfaceVariant,
          ),
        ),
      ),
    ),
  );
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.transaction});
  final KasModel transaction;
  @override
  Widget build(BuildContext context) {
    final incoming = transaction.isMasuk;
    final color = incoming ? _FinanceColors.tertiary : _FinanceColors.primary;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _FinanceColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: color.withValues(alpha: .1),
                child: Icon(
                  incoming ? Icons.arrow_downward : Icons.arrow_upward,
                  color: color,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _FinanceText.transactionTitle,
                    ),
                    Text(
                      '${transaction.category} • ${transaction.recordedByName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _FinanceText.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                transaction.formattedAmount,
                style: _FinanceText.metric.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: incoming
                      ? _FinanceColors.secondaryFixed
                      : _FinanceColors.errorContainer,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  incoming ? 'Kas Masuk' : 'Kas Keluar',
                  style: _FinanceText.smallMuted,
                ),
              ),
              Text(
                _formatDate(transaction.transactionDate),
                style: _FinanceText.smallMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Text(
      'Belum ada transaksi.',
      textAlign: TextAlign.center,
      style: _FinanceText.bodySmall,
    ),
  );
}

String _rupiah(int value) =>
    'Rp ${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

class _FinanceColors {
  const _FinanceColors._();
  static const surface = Color(0xFFF9F9FF);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF0F3FF);
  static const primary = Color(0xFFB80035);
  static const primaryContainer = Color(0xFFE11D48);
  static const secondaryFixed = Color(0xFFCCE5FF);
  static const tertiary = Color(0xFF006847);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onSurfaceVariant = Color(0xFF5C3F40);
}

class _FinanceText {
  const _FinanceText._();
  static const overline = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.primary,
  );
  static const pageTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 24,
    height: 32 / 24,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const bodySmall = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const balance = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 36,
    height: 44 / 36,
    fontWeight: FontWeight.w700,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const metric = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );
  static const smallMuted = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 10,
    height: 14 / 10,
    letterSpacing: .4,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const sectionTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const filter = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w600,
  );
  static const transactionTitle = TextStyle(
    fontFamily: AppTheme.bodyFont,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurfaceVariant,
  );
  static const modalTitle = TextStyle(
    fontFamily: AppTheme.displayFont,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: _FinanceColors.onSurfaceVariant,
  );
}

class _FinanceShadows {
  const _FinanceShadows._();
  static const card = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 5,
    offset: Offset(0, 2),
  );
  static const small = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 4,
    offset: Offset(0, 1),
  );
}
