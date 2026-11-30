import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/wallet.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';

class WalletTransferSheet extends StatefulWidget {
  const WalletTransferSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const WalletTransferSheet(),
    );
  }

  @override
  State<WalletTransferSheet> createState() => _WalletTransferSheetState();
}

class _WalletTransferSheetState extends State<WalletTransferSheet> {
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _adminCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  String? _sourceId;
  String? _targetId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final wallets = context.read<CashbookProvider>().wallets;
    if (wallets.length >= 2) {
      _sourceId = wallets[0].id;
      _targetId = wallets[1].id;
    } else if (wallets.length == 1) {
      _sourceId = wallets[0].id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _adminCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final nominal = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    final admin = int.tryParse(_adminCtrl.text.trim()) ?? 0;
    if (nominal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal pindah saldo > 0.')),
      );
      return;
    }
    if (_sourceId == null || _targetId == null || _sourceId == _targetId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih dompet asal dan tujuan yang berbeda.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final bizId = context.read<BusinessProvider>().activeBusiness?.id;
      if (bizId == null) return;
      await context.read<CashbookProvider>().transferWallet(
        businessId: bizId,
        sourceWalletId: _sourceId!,
        targetWalletId: _targetId!,
        nominal: nominal,
        biayaAdmin: admin,
        tanggalLokal: DateHelper.toLocalDateKey(DateTime.now()),
        catatan: _noteCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal pindah saldo: $e')),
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
    final textSecondary = BonColors.textSecondaryOf(context);
    final nominal = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    final admin = int.tryParse(_adminCtrl.text.trim()) ?? 0;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Pindah Saldo / Pencairan QRIS',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Tidak dihitung sebagai omzet atau beban ganda.',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
              const SizedBox(height: 14),
              if (wallets.length < 2)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: BonColors.receivable.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Text(
                    'Tambahkan minimal 2 dompet (misal Bank / QRIS) di menu '
                    'Kelola Dompet untuk memindahkan saldo.',
                  ),
                )
              else ...<Widget>[
                DropdownButtonFormField<String>(
                  initialValue: _sourceId,
                  decoration: const InputDecoration(labelText: 'Dari Dompet'),
                  items: wallets.map(_walletOption).toList(),
                  onChanged: (v) => setState(() => _sourceId = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _targetId,
                  decoration: const InputDecoration(labelText: 'Ke Dompet'),
                  items: wallets.map(_walletOption).toList(),
                  onChanged: (v) => setState(() => _targetId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nominal Pindah',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _adminCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Biaya Admin Transfer (Opsional)',
                    prefixText: 'Rp ',
                    hintText: '0',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (Opsional)',
                    hintText: 'Misal: Cairkan QRIS ke BRI',
                  ),
                ),
                if (nominal > 0) ...<Widget>[
                  const SizedBox(height: 10),
                  Text(
                    'Dipotong dari asal: ${CurrencyFormatter.formatRp(nominal + admin)} • '
                    'Masuk tujuan: ${CurrencyFormatter.formatRp(nominal)}',
                    style: BonTheme.moneyStyle(
                      const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: BonColors.bankQris,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BonColors.bankQris,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Proses Pindah Saldo'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  DropdownMenuItem<String> _walletOption(WalletWithBalance w) {
    return DropdownMenuItem<String>(
      value: w.id,
      child: Text('${w.nama} (${CurrencyFormatter.formatRp(w.saldoAkhir)})'),
    );
  }
}
