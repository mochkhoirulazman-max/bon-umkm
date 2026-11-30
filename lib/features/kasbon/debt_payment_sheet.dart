import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../data/models/debt.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/debt_provider.dart';

class DebtPaymentSheet extends StatefulWidget {
  const DebtPaymentSheet({super.key, required this.item});

  final DebtWithContact item;

  static Future<void> show(BuildContext context, DebtWithContact item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DebtPaymentSheet(item: item),
    );
  }

  @override
  State<DebtPaymentSheet> createState() => _DebtPaymentSheetState();
}

class _DebtPaymentSheetState extends State<DebtPaymentSheet> {
  late final TextEditingController _amountCtrl;
  final TextEditingController _noteCtrl = TextEditingController();
  String _selectedWalletId = '';
  late String _tanggalBayar;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(
      text: widget.item.debt.sisaKasbon.toString(),
    );
    _tanggalBayar = DateHelper.toLocalDateKey(DateTime.now());
    final wallets = context.read<CashbookProvider>().wallets;
    if (wallets.isNotEmpty) {
      _selectedWalletId = wallets.first.id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final sisa = widget.item.debt.sisaKasbon;
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amount <= 0 || amount > sisa) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nominal bayar harus antara Rp 1 s.d. ${CurrencyFormatter.formatRp(sisa)}.',
          ),
        ),
      );
      return;
    }
    if (_selectedWalletId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih dompet pembayaran.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await context.read<DebtProvider>().payDebt(
        debtId: widget.item.debt.id,
        walletId: _selectedWalletId,
        nominal: amount,
        tanggalLokal: _tanggalBayar,
        catatan: _noteCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mencatat pembayaran: $e')),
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
    final sisa = widget.item.debt.sisaKasbon;
    final isPiutang = widget.item.debt.jenis == DebtType.piutang;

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
                isPiutang
                    ? 'Terima Cicilan / Pelunasan'
                    : 'Bayar Utang Supplier',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.item.contactName} • Sisa: ${CurrencyFormatter.formatRp(sisa)}',
                style: BonTheme.moneyStyle(
                  const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: BonColors.receivable,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  labelText: 'Nominal Bayar',
                  prefixText: 'Rp ',
                  suffixIcon: TextButton(
                    onPressed: () {
                      _amountCtrl.text = sisa.toString();
                    },
                    child: const Text('Lunas'),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (wallets.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _selectedWalletId,
                  decoration: InputDecoration(
                    labelText: isPiutang ? 'Masuk ke Dompet' : 'Ambil dari Dompet',
                  ),
                  items: wallets
                      .map(
                        (w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(w.nama),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedWalletId = v);
                  },
                ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  hintText: 'Misal: Transfer BCA / Tunai',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Catat Pembayaran'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
