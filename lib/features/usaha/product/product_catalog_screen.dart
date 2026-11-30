import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/pro_gate_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/product.dart';
import '../../../providers/product_receipt_provider.dart';
import '../../../providers/settings_license_provider.dart';
import 'barcode_scanner_screen.dart';
import 'product_form_sheet.dart';
import 'stock_action_sheets.dart';

class ProductCatalogScreen extends StatefulWidget {
  const ProductCatalogScreen({super.key});

  @override
  State<ProductCatalogScreen> createState() => _ProductCatalogScreenState();
}

class _ProductCatalogScreenState extends State<ProductCatalogScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanSearch() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Scan Barcode Kamera',
    )) {
      return;
    }
    final code = await BarcodeScannerScreen.scan(context);
    if (code == null || !mounted) return;
    _searchCtrl.text = code;
    await context.read<ProductReceiptProvider>().setProductSearch(code);
  }

  @override
  Widget build(BuildContext context) {
    final products = context.select<ProductReceiptProvider, List<Product>>(
      (p) => p.products,
    );
    final onlyLowStock = context.select<ProductReceiptProvider, bool>(
      (p) => p.onlyLowStock,
    );
    final hasPro = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hasProAccess,
    );
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Produk & Stok'),
        actions: <Widget>[
          IconButton(
            onPressed: _scanSearch,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            tooltip: 'Cari via Barcode',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (!ProGateHelper.canAddProduct(
            hasProAccess: hasPro,
            currentActiveCount: products.length,
          )) {
            ProGateHelper.requirePro(
              context,
              featureName: 'Katalog Produk Tanpa Batas',
              reason:
                  'Mode Gratis dibatasi maksimal 20 produk aktif. Upgrade BON PRO untuk produk tanpa batas.',
            );
            return;
          }
          ProductFormSheet.show(context);
        },
        backgroundColor: BonColors.emeraldStart,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('Tambah Produk'),
            if (!hasPro && products.length >= 20) ...<Widget>[
              const SizedBox(width: 6),
              const ProCrownMiniBadge(compact: true),
            ],
          ],
        ),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) {
                      context.read<ProductReceiptProvider>().setProductSearch(v);
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nama produk atau SKU...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                context
                                    .read<ProductReceiptProvider>()
                                    .setProductSearch('');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Stok Tipis'),
                  selected: onlyLowStock,
                  selectedColor: BonColors.receivable.withValues(alpha: 0.18),
                  onSelected: (v) {
                    context.read<ProductReceiptProvider>().setOnlyLowStock(v);
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada produk di katalog.',
                      style: TextStyle(color: textSecondary),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: products.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final p = products[index];
                      return _ProductCard(product: p);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final stockColor = product.isOutOfStock
        ? BonColors.expense
        : (product.isLowStock ? BonColors.receivable : BonColors.income);

    return BonCard(
      onTap: () => ProductFormSheet.show(context, editProduct: product),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: product.fotoPath != null && product.fotoPath!.isNotEmpty
                ? Image(
                    image: ResizeImage(
                      FileImage(File(product.fotoPath!)),
                      width: 240,
                    ),
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _placeholderBox(),
                  )
                : _placeholderBox(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        product.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: stockColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Stok ${product.stokSaatIni} ${product.satuan}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: stockColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'Jual: ${CurrencyFormatter.formatRp(product.hargaJual)} • '
                  'HPP: ${CurrencyFormatter.formatRp(product.hargaBeliHpp)}',
                  style: BonTheme.moneyStyle(
                    TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Text(
                      'Margin ${product.marginPercent.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: BonColors.emeraldStart,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => RestockSheet.show(context, product),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          '+ Restok',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: BonColors.bankQris,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => StockOpnameSheet.show(context, product),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Text(
                          'Opname',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholderBox() {
    return Container(
      width: 54,
      height: 54,
      color: BonColors.emeraldStart.withValues(alpha: 0.12),
      child: const Icon(
        Icons.inventory_2_outlined,
        color: BonColors.emeraldStart,
      ),
    );
  }
}
