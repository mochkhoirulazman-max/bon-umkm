import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/date_helper.dart';
import '../../../data/models/product.dart';
import '../../../providers/business_provider.dart';
import '../../../providers/cashbook_provider.dart';
import '../../../providers/product_receipt_provider.dart';

class RestockSheet extends StatefulWidget {
  const RestockSheet({super.key, required this.product});

  final Product product;

  static Future<void> show(BuildContext context, Product product) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RestockSheet(product: product),
    );
  }

  @override
  State<RestockSheet> createState() => _RestockSheetState();
}

class _RestockSheetState extends State<RestockSheet> {
  final TextEditingController _qtyCtrl = TextEditingController(text: '10');
  late final TextEditingController _costCtrl;
  bool _recordExpense = true;
  String _walletId = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _costCtrl = TextEditingController(
      text: (widget.product.hargaBeliHpp * 10).toString(),
    );
    final wallets = context.read<CashbookProvider>().wallets;
    if (wallets.isNotEmpty) {
      _walletId = wallets.first.id;
    }
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final cost = int.tryParse(_costCtrl.text.trim()) ?? 0;
    if (qty <= 0) return;

    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;

    setState(() => _saving = true);
    try {
      await context.read<ProductReceiptProvider>().restockProduct(
        businessId: bizId,
        productId: widget.product.id,
        qtyAdded: qty,
        totalCost: cost,
        recordExpense: _recordExpense && cost > 0 && _walletId.isNotEmpty,
        walletId: _walletId,
        tanggalLokal: DateHelper.toLocalDateKey(DateTime.now()),
      );
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal restok: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = context.watch<CashbookProvider>().wallets;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Restok / Kulakan: ${widget.product.nama}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              onChanged: (v) {
                final q = int.tryParse(v) ?? 0;
                _costCtrl.text = (q * widget.product.hargaBeliHpp).toString();
              },
              decoration: InputDecoration(
                labelText: 'Tambah Stok (${widget.product.satuan})',
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Catat Pengeluaran Belanja ke Dompet',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              value: _recordExpense,
              onChanged: (v) => setState(() => _recordExpense = v),
            ),
            if (_recordExpense) ...<Widget>[
              TextField(
                controller: _costCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Total Biaya Kulakan',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              if (wallets.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: _walletId,
                  decoration: const InputDecoration(labelText: 'Dari Dompet'),
                  items: wallets
                      .map(
                        (w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(w.nama),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _walletId = v);
                  },
                ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Simpan Restok'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StockOpnameSheet extends StatefulWidget {
  const StockOpnameSheet({super.key, required this.product});

  final Product product;

  static Future<void> show(BuildContext context, Product product) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => StockOpnameSheet(product: product),
    );
  }

  @override
  State<StockOpnameSheet> createState() => _StockOpnameSheetState();
}

class _StockOpnameSheetState extends State<StockOpnameSheet> {
  late final TextEditingController _stockCtrl;
  final TextEditingController _reasonCtrl = TextEditingController(
    text: 'Koreksi stok fisik',
  );
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _stockCtrl = TextEditingController(
      text: widget.product.stokSaatIni.toString(),
    );
  }

  @override
  void dispose() {
    _stockCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final newStock = int.tryParse(_stockCtrl.text.trim()) ?? 0;
    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;

    setState(() => _saving = true);
    try {
      await context.read<ProductReceiptProvider>().adjustProductStock(
        businessId: bizId,
        productId: widget.product.id,
        newStock: newStock,
        reason: _reasonCtrl.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Stok Opname: ${widget.product.nama}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _stockCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(
                labelText: 'Stok Fisik Sebenarnya (${widget.product.satuan})',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Alasan Penyesuaian',
                hintText: 'Rusak / Kedaluwarsa / Hilang',
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                child: const Text('Update Stok'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
