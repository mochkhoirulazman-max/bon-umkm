import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/utils/image_storage_helper.dart';
import '../../../core/utils/pro_gate_helper.dart';
import '../../../data/models/product.dart';
import '../../../providers/business_provider.dart';
import '../../../providers/product_receipt_provider.dart';
import '../../../providers/settings_license_provider.dart';
import 'barcode_scanner_screen.dart';
import 'widgets/product_form_widgets.dart';

class ProductFormSheet extends StatefulWidget {
  const ProductFormSheet({
    super.key,
    this.editProduct,
    this.prefillName,
    this.prefillHpp,
    this.prefillSellPrice,
    this.prefillUnit,
  });

  final Product? editProduct;
  final String? prefillName;
  final int? prefillHpp;
  final int? prefillSellPrice;
  final String? prefillUnit;

  static Future<Product?> show(
    BuildContext context, {
    Product? editProduct,
    String? prefillName,
    int? prefillHpp,
    int? prefillSellPrice,
    String? prefillUnit,
  }) {
    return showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ProductFormSheet(
        editProduct: editProduct,
        prefillName: prefillName,
        prefillHpp: prefillHpp,
        prefillSellPrice: prefillSellPrice,
        prefillUnit: prefillUnit,
      ),
    );
  }

  @override
  State<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<ProductFormSheet> {
  static const List<String> _units = <String>[
    'pcs',
    'porsi',
    'kg',
    'gram',
    'liter',
    'dus',
    'pak',
    'botol',
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _catCtrl;
  late final TextEditingController _hppCtrl;
  late final TextEditingController _sellCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _minStockCtrl;
  late String _satuan;
  String? _photoPath;
  bool _isSaving = false;

  bool get _isEdit => widget.editProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.editProduct;
    _nameCtrl = TextEditingController(
      text: p?.nama ?? widget.prefillName ?? '',
    );
    _skuCtrl = TextEditingController(text: p?.skuBarcode ?? '');
    _catCtrl = TextEditingController(text: p?.kategoriProduk ?? 'Umum');
    _hppCtrl = TextEditingController(
      text: (p?.hargaBeliHpp ?? widget.prefillHpp ?? 0).toString(),
    );
    _sellCtrl = TextEditingController(
      text: (p?.hargaJual ?? widget.prefillSellPrice ?? 0).toString(),
    );
    _stockCtrl = TextEditingController(text: (p?.stokSaatIni ?? 0).toString());
    _minStockCtrl = TextEditingController(
      text: (p?.stokMinimum ?? 5).toString(),
    );
    final initialUnit = p?.satuan ?? widget.prefillUnit ?? 'pcs';
    _satuan = _units.contains(initialUnit) ? initialUnit : 'pcs';
    _photoPath = p?.fotoPath;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _catCtrl.dispose();
    _hppCtrl.dispose();
    _sellCtrl.dispose();
    _stockCtrl.dispose();
    _minStockCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanSku() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Scan Barcode Kamera',
    )) {
      return;
    }
    final code = await BarcodeScannerScreen.scan(context);
    if (code != null && mounted) {
      setState(() => _skuCtrl.text = code);
    }
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 960,
      imageQuality: 78,
    );
    if (file == null) return;
    final saved = await ImageStorageHelper.saveReceiptPhoto(file.path);
    if (!mounted) return;
    setState(() => _photoPath = saved);
  }

  Future<void> _save() async {
    final nama = _nameCtrl.text.trim();
    if (nama.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama produk.')),
      );
      return;
    }
    final hpp = int.tryParse(_hppCtrl.text.trim()) ?? 0;
    final sell = int.tryParse(_sellCtrl.text.trim()) ?? 0;
    final stock = int.tryParse(_stockCtrl.text.trim()) ?? 0;
    final minStock = int.tryParse(_minStockCtrl.text.trim()) ?? 5;

    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;

    setState(() => _isSaving = true);
    try {
      final provider = context.read<ProductReceiptProvider>();
      Product result;
      if (_isEdit) {
        final old = widget.editProduct!;
        result = Product(
          id: old.id,
          businessId: old.businessId,
          nama: nama,
          skuBarcode: _skuCtrl.text.trim().isEmpty ? null : _skuCtrl.text.trim(),
          kategoriProduk:
              _catCtrl.text.trim().isEmpty ? 'Umum' : _catCtrl.text.trim(),
          satuan: _satuan,
          hargaBeliHpp: hpp,
          hargaJual: sell,
          stokSaatIni: stock,
          stokMinimum: minStock,
          fotoPath: _photoPath,
          isActive: old.isActive,
          createdAt: old.createdAt,
        );
        await provider.updateProduct(result);
      } else {
        final hasPro = context.read<SettingsLicenseProvider>().hasProAccess;
        if (!ProGateHelper.canAddProduct(
          hasProAccess: hasPro,
          currentActiveCount: provider.products.length,
        )) {
          ProGateHelper.requirePro(
            context,
            featureName: 'Katalog Produk Tanpa Batas',
          );
          return;
        }
        result = await provider.createProduct(
          businessId: bizId,
          nama: nama,
          skuBarcode: _skuCtrl.text.trim(),
          kategoriProduk: _catCtrl.text.trim(),
          satuan: _satuan,
          hargaBeliHpp: hpp,
          hargaJual: sell,
          stokSaatIni: stock,
          stokMinimum: minStock,
          fotoPath: _photoPath,
        );
      }
      if (!mounted) return;
      Navigator.pop<Product>(context, result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan produk: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hpp = int.tryParse(_hppCtrl.text.trim()) ?? 0;
    final sell = int.tryParse(_sellCtrl.text.trim()) ?? 0;
    final textSecondary = BonColors.textSecondaryOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.6,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: <Widget>[
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Row(
                  children: <Widget>[
                    Text(
                      _isEdit ? 'Edit Produk' : 'Tambah Produk / Menu',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    if (_isEdit)
                      IconButton(
                        onPressed: () async {
                          await context
                              .read<ProductReceiptProvider>()
                              .archiveProduct(widget.editProduct!.id);
                          if (!context.mounted) return;
                          Navigator.pop(context);
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: BonColors.expense,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: <Widget>[
                    ProductPhotoNameRow(
                      photoPath: _photoPath,
                      nameController: _nameCtrl,
                      onPickPhoto: _pickPhoto,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _catCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Kategori',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _satuan,
                            decoration: const InputDecoration(
                              labelText: 'Satuan',
                            ),
                            items: _units
                                .map(
                                  (u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _satuan = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _skuCtrl,
                      decoration: InputDecoration(
                        labelText: 'SKU / Barcode (Opsional)',
                        suffixIcon: IconButton(
                          onPressed: _scanSku,
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          tooltip: 'Scan Barcode',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _hppCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Harga Beli / HPP',
                              prefixText: 'Rp ',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _sellCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Harga Jual',
                              prefixText: 'Rp ',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ProductMarginBadge(hpp: hpp, sellPrice: sell),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _stockCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Stok Saat Ini',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _minStockCtrl,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Batas Stok Menipis',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    child: const Text('Simpan Produk'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
