import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/models/receipt.dart';

class ReceiptItemDialog extends StatefulWidget {
  const ReceiptItemDialog({super.key, this.initial});

  final ReceiptItemDraft? initial;

  static Future<ReceiptItemDraft?> show(
    BuildContext context, {
    ReceiptItemDraft? initial,
  }) {
    return showDialog<ReceiptItemDraft>(
      context: context,
      builder: (_) => ReceiptItemDialog(initial: initial),
    );
  }

  @override
  State<ReceiptItemDialog> createState() => _ReceiptItemDialogState();
}

class _ReceiptItemDialogState extends State<ReceiptItemDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _discCtrl;

  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    _nameCtrl = TextEditingController(text: item?.namaItem ?? '');
    _qtyCtrl = TextEditingController(text: (item?.qty ?? 1).toString());
    _priceCtrl = TextEditingController(
      text: item != null && item.hargaSatuan > 0
          ? item.hargaSatuan.toString()
          : '',
    );
    _discCtrl = TextEditingController(
      text: item != null && item.diskonItem > 0
          ? item.diskonItem.toString()
          : '0',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _discCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final nama = _nameCtrl.text.trim();
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final price = int.tryParse(_priceCtrl.text.trim()) ?? 0;
    final disc = int.tryParse(_discCtrl.text.trim()) ?? 0;

    if (nama.isEmpty || qty <= 0 || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama barang, qty (> 0), dan harga (> 0).'),
        ),
      );
      return;
    }

    Navigator.pop<ReceiptItemDraft>(
      context,
      ReceiptItemDraft(
        productId: widget.initial?.productId,
        namaItem: nama,
        qty: qty,
        hargaSatuan: price,
        diskonItem: disc < 0 ? 0 : disc,
        hppSatuan: widget.initial?.hppSatuan ?? 0,
        satuan: widget.initial?.satuan ?? 'pcs',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Tambah Item Manual' : 'Edit Item'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Barang / Jasa',
                hintText: 'Misal: Nasi Goreng Spesial',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(labelText: 'Qty'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Harga Satuan',
                      prefixText: 'Rp ',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _discCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: const InputDecoration(
                labelText: 'Diskon Item (Opsional)',
                prefixText: 'Rp ',
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
