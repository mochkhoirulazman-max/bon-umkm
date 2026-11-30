import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/utils/pro_gate_helper.dart';
import '../../../core/widgets/searchable_picker.dart';
import '../../../core/widgets/spotlight_guide.dart';
import '../../../data/models/contact.dart';
import '../../../data/models/product.dart';
import '../../../data/models/receipt.dart';
import '../../../providers/business_provider.dart';
import '../../../providers/cashbook_provider.dart';
import '../../../providers/debt_provider.dart';
import '../../../providers/product_receipt_provider.dart';
import '../../../providers/settings_license_provider.dart';
import '../product/barcode_scanner_screen.dart';
import 'receipt_preview_screen.dart';
import 'widgets/receipt_builder_sections.dart';
import 'widgets/receipt_item_dialog.dart';

class ReceiptBuilderScreen extends StatefulWidget {
  const ReceiptBuilderScreen({super.key});

  @override
  State<ReceiptBuilderScreen> createState() => _ReceiptBuilderScreenState();
}

class _ReceiptBuilderScreenState extends State<ReceiptBuilderScreen> {
  static const String _tourKey = 'receipt_builder';
  final List<ReceiptItemDraft> _items = <ReceiptItemDraft>[];
  final TextEditingController _diskonCtrl = TextEditingController(text: '0');
  final TextEditingController _ongkirCtrl = TextEditingController(text: '0');
  final TextEditingController _pajakCtrl = TextEditingController(text: '0');
  final TextEditingController _dpCtrl = TextEditingController(text: '0');
  final TextEditingController _footerCtrl = TextEditingController(
    text: 'Terima kasih sudah berbelanja!',
  );

  final GlobalKey _addItemBarKey = GlobalKey();
  final GlobalKey _paymentSectionKey = GlobalKey();
  final GlobalKey _saveBtnKey = GlobalKey();

  ReceiptPaymentStatus _status = ReceiptPaymentStatus.lunas;
  ContactWithBalance? _selectedContact;
  String _selectedWalletId = '';
  late String _tanggalLokal;
  String? _dueDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tanggalLokal = DateHelper.toLocalDateKey(DateTime.now());
    final wallets = context.read<CashbookProvider>().wallets;
    if (wallets.isNotEmpty) {
      _selectedWalletId = wallets.first.id;
    }
    Future<void>.delayed(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      final settings = context.read<SettingsLicenseProvider>();
      if (!settings.hasSeenTour(_tourKey)) {
        _showTour();
      }
    });
  }

  void _showTour() {
    final settings = context.read<SettingsLicenseProvider>();
    SpotlightGuide.show(
      context,
      steps: <SpotlightStep>[
        SpotlightStep(
          targetKey: _addItemBarKey,
          title: 'Tambah Item Cepat',
          description:
              'Pilih barang dari Katalog, ketik Item Manual, atau pindai Barcode dengan kamera.',
        ),
        SpotlightStep(
          targetKey: _paymentSectionKey,
          title: 'Pilih Status Lunas, DP, atau Kasbon',
          description:
              'Jika DP atau Kasbon, sisa tagihan otomatis tercatat di Buku Kasbon pelanggan.',
        ),
        SpotlightStep(
          targetKey: _saveBtnKey,
          title: 'Simpan, Kirim WA & Cetak Thermal',
          description:
              'Ketuk Simpan & Cetak BON untuk masuk ke kas, potong stok, lalu kirim ke WA atau printer Bluetooth.',
        ),
      ],
      onCompleted: () => settings.markTourSeen(_tourKey),
      onSkipAll: () => settings.markAllToursSeen(),
    );
  }

  @override
  void dispose() {
    _diskonCtrl.dispose();
    _ongkirCtrl.dispose();
    _pajakCtrl.dispose();
    _dpCtrl.dispose();
    _footerCtrl.dispose();
    super.dispose();
  }

  int get _subtotal => _items.fold<int>(0, (s, e) => s + e.lineTotal);
  int get _diskon => int.tryParse(_diskonCtrl.text.trim()) ?? 0;
  int get _ongkir => int.tryParse(_ongkirCtrl.text.trim()) ?? 0;
  int get _pajak => int.tryParse(_pajakCtrl.text.trim()) ?? 0;
  int get _totalAkhir =>
      (_subtotal - _diskon + _ongkir + _pajak).clamp(0, 1 << 60);

  Future<void> _addFromCatalog() async {
    final products = context.read<ProductReceiptProvider>().products;
    final picked = await SearchablePicker.show<Product>(
      context,
      title: 'Pilih Produk dari Katalog',
      items: products,
      itemTitle: (p) => p.nama,
      itemSubtitle: (p) =>
          '${CurrencyFormatter.formatRp(p.hargaJual)} • Stok: ${p.stokSaatIni} ${p.satuan}',
      searchTextOf: (p) =>
          '${p.nama} ${p.skuBarcode ?? ''} ${p.kategoriProduk}',
      emptyText: 'Belum ada produk. Tambah item manual atau isi Katalog dulu.',
    );
    if (picked == null || !mounted) return;
    _appendProduct(picked);
  }

  Future<void> _addByBarcode() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Scan Barcode Kamera',
    )) {
      return;
    }
    final code = await BarcodeScannerScreen.scan(context);
    if (code == null || !mounted) return;
    final prod = await context
        .read<ProductReceiptProvider>()
        .findProductByBarcode(code);
    if (!mounted) return;
    if (prod == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Barcode $code belum terdaftar di katalog.')),
      );
      return;
    }
    _appendProduct(prod);
  }

  void _appendProduct(Product p) {
    setState(() {
      final idx = _items.indexWhere((e) => e.productId == p.id);
      if (idx >= 0) {
        _changeQty(idx, 1);
      } else {
        _items.add(
          ReceiptItemDraft(
            productId: p.id,
            namaItem: p.nama,
            qty: 1,
            hargaSatuan: p.hargaJual,
            hppSatuan: p.hargaBeliHpp,
            satuan: p.satuan,
          ),
        );
      }
    });
  }

  void _changeQty(int index, int delta) {
    setState(() {
      final it = _items[index];
      final nextQty = it.qty + delta;
      if (nextQty <= 0) {
        _items.removeAt(index);
      } else {
        _items[index] = ReceiptItemDraft(
          productId: it.productId,
          namaItem: it.namaItem,
          qty: nextQty,
          hargaSatuan: it.hargaSatuan,
          diskonItem: it.diskonItem,
          hppSatuan: it.hppSatuan,
          satuan: it.satuan,
        );
      }
    });
  }

  Future<void> _addManualItem() async {
    final draft = await ReceiptItemDialog.show(context);
    if (draft == null || !mounted) return;
    setState(() => _items.add(draft));
  }

  Future<void> _pickContact() async {
    final contacts = context.read<DebtProvider>().contacts;
    final picked = await SearchablePicker.show<ContactWithBalance>(
      context,
      title: 'Pilih Pelanggan',
      items: contacts,
      itemTitle: (c) => c.nama,
      itemSubtitle: (c) => c.noWa,
      searchTextOf: (c) => '${c.nama} ${c.noWa}',
      addButtonLabel: 'Pelanggan Baru',
      onAddNew: QuickCreateCustomerDialog.show,
    );
    if (picked != null && mounted) {
      setState(() => _selectedContact = picked);
    }
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = DateHelper.toLocalDateKey(picked));
    }
  }

  Future<void> _saveReceipt() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal 1 item ke nota.')),
      );
      return;
    }
    if (_selectedWalletId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih dompet pembayaran.')),
      );
      return;
    }
    final dpAmount = int.tryParse(_dpCtrl.text.trim()) ?? 0;
    final dibayar = _status == ReceiptPaymentStatus.lunas
        ? _totalAkhir
        : (_status == ReceiptPaymentStatus.dp ? dpAmount : 0);

    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;
    final deductStock =
        context.read<SettingsLicenseProvider>().enableStockModule;

    setState(() => _saving = true);
    try {
      final created =
          await context.read<ProductReceiptProvider>().createReceipt(
        businessId: bizId,
        walletId: _selectedWalletId,
        contactId: _selectedContact?.id,
        items: List<ReceiptItemDraft>.from(_items),
        diskonNota: _diskon,
        ongkir: _ongkir,
        pajak: _pajak,
        dibayar: dibayar,
        statusBayar: _status,
        tanggalLokal: _tanggalLokal,
        tanggalJatuhTempo: _dueDate,
        footerNote: _footerCtrl.text,
        deductStock: deductStock,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ReceiptPreviewScreen(data: created),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat nota: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = context.watch<CashbookProvider>().wallets;
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Nota Digital (BON)'),
        actions: <Widget>[
          IconButton(
            onPressed: _showTour,
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: 'Panduan Buat Nota',
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: <Widget>[
                Row(
                  key: _addItemBarKey,
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _addFromCatalog,
                        icon: const Icon(Icons.inventory_2_outlined, size: 17),
                        label: const Text('Dari Katalog'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _addManualItem,
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: const Text('Item Manual'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      onPressed: _addByBarcode,
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      tooltip: 'Scan Barcode',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ReceiptDraftItemsList(
                  items: _items,
                  onDecrement: (i) => _changeQty(i, -1),
                  onIncrement: (i) => _changeQty(i, 1),
                ),
                const SizedBox(height: 10),
                ReceiptAdjustmentsRow(
                  diskonCtrl: _diskonCtrl,
                  ongkirCtrl: _ongkirCtrl,
                  pajakCtrl: _pajakCtrl,
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: 12),
                ReceiptPaymentSection(
                  key: _paymentSectionKey,
                  status: _status,
                  onStatusChanged: (v) => setState(() => _status = v),
                  customerName: _selectedContact?.nama,
                  onPickContact: _pickContact,
                  dpCtrl: _dpCtrl,
                  wallets: wallets,
                  selectedWalletId: _selectedWalletId,
                  onWalletChanged: (v) => setState(() => _selectedWalletId = v),
                  dueDate: _dueDate,
                  onPickDueDate: _pickDueDate,
                  footerCtrl: _footerCtrl,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            decoration: BoxDecoration(
              color: BonColors.cardOf(context),
              border: Border(top: BorderSide(color: BonColors.borderOf(context))),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Total Nota',
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                      Text(
                        CurrencyFormatter.formatRp(_totalAkhir),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: BonColors.emeraldStart,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  key: _saveBtnKey,
                  onPressed: _saving ? null : _saveReceipt,
                  child: Text(_saving ? 'Menyimpan...' : 'Simpan & Cetak BON'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
