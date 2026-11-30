import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/opname.dart';
import '../../data/models/wallet.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';

class CashOpnameScreen extends StatefulWidget {
  const CashOpnameScreen({super.key});

  @override
  State<CashOpnameScreen> createState() => _CashOpnameScreenState();
}

class _CashOpnameScreenState extends State<CashOpnameScreen> {
  final Map<int, int> _counts = <int, int>{
    for (final d in AppConstants.opnameDenominations) d: 0,
  };
  final Map<int, TextEditingController> _controllers =
      <int, TextEditingController>{};
  final TextEditingController _noteCtrl = TextEditingController();

  String? _selectedWalletId;
  bool _createAdjustment = true;
  bool _isSaving = false;
  List<CashOpname> _history = <CashOpname>[];

  @override
  void initState() {
    super.initState();
    for (final d in AppConstants.opnameDenominations) {
      _controllers[d] = TextEditingController(text: '0');
    }
    final wallets = context.read<CashbookProvider>().wallets;
    final cashWallets =
        wallets.where((w) => w.tipe == WalletType.tunai).toList();
    if (cashWallets.isNotEmpty) {
      _selectedWalletId = cashWallets.first.id;
    } else if (wallets.isNotEmpty) {
      _selectedWalletId = wallets.first.id;
    }
    _loadHistory();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;
    final list =
        await context.read<CashbookProvider>().getOpnameHistory(bizId);
    if (!mounted) return;
    setState(() => _history = list);
  }

  int get _totalFisik {
    var sum = 0;
    for (final entry in _counts.entries) {
      sum += entry.key * entry.value;
    }
    return sum;
  }

  void _setCount(int denom, int nextQty) {
    final safe = nextQty < 0 ? 0 : nextQty;
    setState(() {
      _counts[denom] = safe;
      _controllers[denom]?.text = safe.toString();
    });
  }

  Future<void> _saveOpname() async {
    if (_selectedWalletId == null) return;
    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;

    setState(() => _isSaving = true);
    try {
      final result = await context.read<CashbookProvider>().saveCashOpname(
        businessId: bizId,
        walletId: _selectedWalletId!,
        tanggalLokal: DateHelper.toLocalDateKey(DateTime.now()),
        counts: Map<int, int>.from(_counts),
        createAdjustment: _createAdjustment,
        catatan: _noteCtrl.text,
      );
      await _loadHistory();
      if (!mounted) return;
      final statusMsg = result.selisih == 0
          ? 'Cash Opname Cocok! Selisih Rp 0.'
          : 'Opname tersimpan (Selisih ${CurrencyFormatter.formatRp(result.selisih, showSign: true)}).';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(statusMsg)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal simpan opname: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = context.watch<CashbookProvider>().wallets;
    final selectedWallet = wallets.where((w) => w.id == _selectedWalletId).toList();
    final saldoSistem =
        selectedWallet.isNotEmpty ? selectedWallet.first.saldoAkhir : 0;
    final totalFisik = _totalFisik;
    final selisih = totalFisik - saldoSistem;
    final isMatched = selisih == 0;
    final statusColor = isMatched
        ? BonColors.income
        : selisih > 0
        ? BonColors.bankQris
        : BonColors.expense;
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Cash Opname Tutup Warung')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: <Widget>[
          if (wallets.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: _selectedWalletId,
              decoration: const InputDecoration(labelText: 'Dompet yang Dihitung'),
              items: wallets
                  .map(
                    (w) => DropdownMenuItem(
                      value: w.id,
                      child: Text(
                        '${w.nama} (${CurrencyFormatter.formatRp(w.saldoAkhir)})',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedWalletId = v),
            ),
          const SizedBox(height: 12),
          BonCard(
            borderColor: statusColor.withValues(alpha: 0.45),
            color: statusColor.withValues(alpha: 0.08),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _SummaryCol(
                        label: 'Saldo Sistem',
                        value: CurrencyFormatter.formatRp(saldoSistem),
                      ),
                    ),
                    Expanded(
                      child: _SummaryCol(
                        label: 'Uang Fisik',
                        value: CurrencyFormatter.formatRp(totalFisik),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  children: <Widget>[
                    Icon(
                      isMatched
                          ? Icons.verified_rounded
                          : Icons.warning_amber_rounded,
                      color: statusColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isMatched
                            ? 'Cocok ✓ (0 Selisih)'
                            : selisih > 0
                            ? 'Lebih ${CurrencyFormatter.formatRp(selisih)}'
                            : 'Kurang ${CurrencyFormatter.formatRp(selisih.abs())}',
                        style: BonTheme.moneyStyle(
                          TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Hitung Lembaran / Koin Fisik',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...AppConstants.opnameDenominations.map((denom) {
            final qty = _counts[denom] ?? 0;
            final subtotal = denom * qty;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: BonCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 98,
                      child: Text(
                        CurrencyFormatter.formatRp(denom),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _setCount(denom, qty - 1),
                      icon: const Icon(Icons.remove_circle_outline, size: 22),
                      visualDensity: VisualDensity.compact,
                    ),
                    SizedBox(
                      width: 56,
                      child: TextField(
                        controller: _controllers[denom],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) {
                          setState(() {
                            _counts[denom] = int.tryParse(v) ?? 0;
                          });
                        },
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 6),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _setCount(denom, qty + 1),
                      icon: const Icon(
                        Icons.add_circle_outline,
                        size: 22,
                        color: BonColors.emeraldStart,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    Expanded(
                      child: Text(
                        CurrencyFormatter.formatRp(subtotal),
                        textAlign: TextAlign.end,
                        style: BonTheme.moneyStyle(
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (!isMatched)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Buat Jurnal Penyesuaian Resmi',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Menyamakan saldo sistem dengan uang fisik di laci',
                style: TextStyle(fontSize: 12),
              ),
              value: _createAdjustment,
              onChanged: (v) => setState(() => _createAdjustment = v ?? true),
            ),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              hintText: 'Catatan tutup kas (opsional)',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveOpname,
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Simpan Hasil Cash Opname'),
            ),
          ),
          if (_history.isNotEmpty) ...<Widget>[
            const SizedBox(height: 22),
            Text(
              'Riwayat Opname Terakhir',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ..._history.take(5).map((item) {
              final ok = item.selisih == 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: BonCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        ok ? Icons.check_circle_outline : Icons.info_outline,
                        color: ok ? BonColors.income : BonColors.receivable,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              DateHelper.formatShortDate(item.tanggalLokal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Fisik: ${CurrencyFormatter.formatRp(item.saldoFisik)} • '
                              'Sistem: ${CurrencyFormatter.formatRp(item.saldoSistem)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        ok
                            ? 'Cocok'
                            : CurrencyFormatter.formatRp(
                                item.selisih,
                                showSign: true,
                              ),
                        style: BonTheme.moneyStyle(
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: ok ? BonColors.income : BonColors.expense,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _SummaryCol extends StatelessWidget {
  const _SummaryCol({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: BonColors.textSecondaryOf(context),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: BonTheme.moneyStyle(
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}
