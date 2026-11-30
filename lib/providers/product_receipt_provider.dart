import 'package:flutter/foundation.dart';

import '../data/models/product.dart';
import '../data/models/receipt.dart';
import '../data/repositories/product_repo.dart';
import '../data/repositories/receipt_repo.dart';

class ProductReceiptProvider extends ChangeNotifier {
  ProductReceiptProvider({
    required ProductRepository productRepo,
    required ReceiptRepository receiptRepo,
    this.onCashbookChanged,
    this.onDebtChanged,
    this.activeOperatorGetter,
  }) : _productRepo = productRepo,
       _receiptRepo = receiptRepo;

  final ProductRepository _productRepo;
  final ReceiptRepository _receiptRepo;
  final Future<void> Function(String businessId)? onCashbookChanged;
  final Future<void> Function(String businessId)? onDebtChanged;
  final String Function()? activeOperatorGetter;

  String get _operator => activeOperatorGetter?.call() ?? 'Pemilik';

  String? _activeBusinessId;
  List<Product> _products = <Product>[];
  List<ReceiptWithItems> _receipts = <ReceiptWithItems>[];
  String _productSearch = '';
  bool _onlyLowStock = false;
  String _receiptSearch = '';
  bool _isLoading = false;

  List<Product> get products => _products;
  List<ReceiptWithItems> get receipts => _receipts;
  String get productSearch => _productSearch;
  bool get onlyLowStock => _onlyLowStock;
  String get receiptSearch => _receiptSearch;
  bool get isLoading => _isLoading;

  int get lowStockCount => _products.where((p) => p.isLowStock).length;

  Future<void> refreshAll(String businessId) async {
    _activeBusinessId = businessId;
    _isLoading = true;
    notifyListeners();

    await _reload(businessId);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _reload(String businessId) async {
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _productRepo.getProducts(
        businessId,
        searchQuery: _productSearch,
        onlyLowStock: _onlyLowStock,
      ),
      _receiptRepo.getReceipts(
        businessId,
        searchQuery: _receiptSearch,
      ),
    ]);
    _products = results[0] as List<Product>;
    _receipts = results[1] as List<ReceiptWithItems>;
  }

  Future<void> setProductSearch(String query) async {
    _productSearch = query;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      _products = await _productRepo.getProducts(
        bizId,
        searchQuery: _productSearch,
        onlyLowStock: _onlyLowStock,
      );
    }
    notifyListeners();
  }

  Future<void> setOnlyLowStock(bool value) async {
    _onlyLowStock = value;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      _products = await _productRepo.getProducts(
        bizId,
        searchQuery: _productSearch,
        onlyLowStock: _onlyLowStock,
      );
    }
    notifyListeners();
  }

  Future<void> setReceiptSearch(String query) async {
    _receiptSearch = query;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      _receipts = await _receiptRepo.getReceipts(
        bizId,
        searchQuery: _receiptSearch,
      );
    }
    notifyListeners();
  }

  Future<Product?> findProductByBarcode(String barcode) async {
    final bizId = _activeBusinessId;
    if (bizId == null) return null;
    return _productRepo.findByBarcode(bizId, barcode);
  }

  Future<Product> createProduct({
    required String businessId,
    required String nama,
    String? skuBarcode,
    String kategoriProduk = 'Umum',
    String satuan = 'pcs',
    required int hargaBeliHpp,
    required int hargaJual,
    int stokSaatIni = 0,
    int stokMinimum = 5,
    String? fotoPath,
  }) async {
    final prod = await _productRepo.createProduct(
      businessId: businessId,
      nama: nama,
      skuBarcode: skuBarcode,
      kategoriProduk: kategoriProduk,
      satuan: satuan,
      hargaBeliHpp: hargaBeliHpp,
      hargaJual: hargaJual,
      stokSaatIni: stokSaatIni,
      stokMinimum: stokMinimum,
      fotoPath: fotoPath,
    );
    await _reload(businessId);
    notifyListeners();
    return prod;
  }

  Future<void> updateProduct(Product product) async {
    await _productRepo.updateProduct(product);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
      notifyListeners();
    }
  }

  Future<void> archiveProduct(String productId) async {
    await _productRepo.archiveProduct(productId);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
      notifyListeners();
    }
  }

  Future<void> restockProduct({
    required String businessId,
    required String productId,
    required int qtyAdded,
    int totalCost = 0,
    bool recordExpense = false,
    String? walletId,
    required String tanggalLokal,
    String catatan = '',
  }) async {
    await _productRepo.restockProduct(
      businessId: businessId,
      productId: productId,
      qtyAdded: qtyAdded,
      totalCost: totalCost,
      recordExpense: recordExpense,
      walletId: walletId,
      tanggalLokal: tanggalLokal,
      catatan: catatan,
      operatorNama: _operator,
    );
    await _reload(businessId);
    notifyListeners();
    if (recordExpense) {
      await onCashbookChanged?.call(businessId);
    }
  }

  Future<void> adjustProductStock({
    required String businessId,
    required String productId,
    required int newStock,
    required String reason,
  }) async {
    await _productRepo.adjustProductStock(
      businessId: businessId,
      productId: productId,
      newStock: newStock,
      reason: reason,
      operatorNama: _operator,
    );
    await _reload(businessId);
    notifyListeners();
  }

  Future<ReceiptWithItems> createReceipt({
    required String businessId,
    required String walletId,
    String? contactId,
    required List<ReceiptItemDraft> items,
    int diskonNota = 0,
    int ongkir = 0,
    int pajak = 0,
    required int dibayar,
    required ReceiptPaymentStatus statusBayar,
    required String tanggalLokal,
    String? tanggalJatuhTempo,
    String catatan = '',
    String footerNote = '',
    bool deductStock = true,
  }) async {
    final created = await _receiptRepo.createReceipt(
      businessId: businessId,
      walletId: walletId,
      contactId: contactId,
      items: items,
      diskonNota: diskonNota,
      ongkir: ongkir,
      pajak: pajak,
      dibayar: dibayar,
      statusBayar: statusBayar,
      tanggalLokal: tanggalLokal,
      tanggalJatuhTempo: tanggalJatuhTempo,
      catatan: catatan,
      footerNote: footerNote,
      deductStock: deductStock,
      operatorNama: _operator,
    );
    await _reload(businessId);
    notifyListeners();
    await onCashbookChanged?.call(businessId);
    if (statusBayar != ReceiptPaymentStatus.lunas) {
      await onDebtChanged?.call(businessId);
    }
    return created;
  }

  Future<bool> voidReceipt(String receiptId, {String reason = ''}) async {
    final ok = await _receiptRepo.voidReceipt(
      receiptId,
      reason: reason,
      operatorNama: _operator,
    );
    final bizId = _activeBusinessId;
    if (ok && bizId != null) {
      await _reload(bizId);
      notifyListeners();
      await onCashbookChanged?.call(bizId);
      await onDebtChanged?.call(bizId);
    }
    return ok;
  }
}
