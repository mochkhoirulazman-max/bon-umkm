import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/product.dart';
import 'audit_repo.dart';

class ProductRepository {
  ProductRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo;

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  static const Uuid _uuid = Uuid();

  Future<List<Product>> getProducts(
    String businessId, {
    String? searchQuery,
    String? category,
    bool onlyLowStock = false,
  }) async {
    final db = await _appDb.database;
    final where = <String>['business_id = ?', 'is_active = 1'];
    final args = <Object>[businessId];

    if (category != null && category.isNotEmpty) {
      where.add('kategori_produk = ?');
      args.add(category);
    }
    if (onlyLowStock) {
      where.add('stok_saat_ini <= stok_minimum');
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final like = '%${searchQuery.trim().toLowerCase()}%';
      where.add(
        '(LOWER(nama) LIKE ? OR LOWER(COALESCE(sku_barcode, \'\')) LIKE ? '
        'OR LOWER(kategori_produk) LIKE ?)',
      );
      args.add(like);
      args.add(like);
      args.add(like);
    }

    final rows = await db.query(
      'products',
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'nama ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> findByBarcode(String businessId, String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return null;
    final db = await _appDb.database;
    final rows = await db.query(
      'products',
      where: 'business_id = ? AND sku_barcode = ? AND is_active = 1',
      whereArgs: <Object>[businessId, trimmed],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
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
    if (nama.trim().isEmpty) {
      throw ArgumentError('Nama produk tidak boleh kosong.');
    }
    if (hargaBeliHpp < 0 || hargaJual < 0) {
      throw ArgumentError('Harga tidak boleh negatif.');
    }
    final db = await _appDb.database;
    final product = Product(
      id: _uuid.v4(),
      businessId: businessId,
      nama: nama.trim(),
      skuBarcode: (skuBarcode != null && skuBarcode.trim().isNotEmpty)
          ? skuBarcode.trim()
          : null,
      kategoriProduk: kategoriProduk.trim().isEmpty
          ? 'Umum'
          : kategoriProduk.trim(),
      satuan: satuan.trim().isEmpty ? 'pcs' : satuan.trim(),
      hargaBeliHpp: hargaBeliHpp,
      hargaJual: hargaJual,
      stokSaatIni: stokSaatIni,
      stokMinimum: stokMinimum < 0 ? 0 : stokMinimum,
      fotoPath: fotoPath,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    await db.insert('products', product.toMap());
    return product;
  }

  Future<void> updateProduct(Product product) async {
    if (product.nama.trim().isEmpty) {
      throw ArgumentError('Nama produk tidak boleh kosong.');
    }
    final db = await _appDb.database;
    await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: <Object>[product.id],
    );
  }

  Future<void> archiveProduct(String productId) async {
    final db = await _appDb.database;
    await db.update(
      'products',
      <String, Object?>{'is_active': 0},
      where: 'id = ?',
      whereArgs: <Object>[productId],
    );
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
    String operatorNama = 'Pemilik',
  }) async {
    if (qtyAdded <= 0) {
      throw ArgumentError('Jumlah tambah stok harus lebih dari 0.');
    }
    if (recordExpense && (walletId == null || walletId.isEmpty || totalCost <= 0)) {
      throw ArgumentError('Pilih dompet dan isi biaya kulakan > 0.');
    }

    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: <Object>[productId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Produk tidak ditemukan.');
      }
      final product = Product.fromMap(rows.first);
      final nextStock = product.stokSaatIni + qtyAdded;

      await txn.update(
        'products',
        <String, Object?>{'stok_saat_ini': nextStock},
        where: 'id = ?',
        whereArgs: <Object>[productId],
      );

      String? expenseTxId;
      if (recordExpense && walletId != null && totalCost > 0) {
        final hppCats = await txn.query(
          'categories',
          where: "business_id = ? AND tipe = 'KELUAR' AND kelompok_akuntansi = 'HPP'",
          whereArgs: <Object>[businessId],
          limit: 1,
        );
        final categoryId =
            hppCats.isNotEmpty ? (hppCats.first['id'] as String) : null;
        final note = catatan.trim().isEmpty
            ? 'Kulakan ${product.nama} (+$qtyAdded ${product.satuan})'
            : 'Kulakan ${product.nama}: ${catatan.trim()}';

        expenseTxId = _uuid.v4();
        await txn.insert('transactions', <String, Object?>{
          'id': expenseTxId,
          'business_id': businessId,
          'wallet_id': walletId,
          'category_id': categoryId,
          'tipe': 'KELUAR',
          'nominal_bruto': totalCost,
          'biaya_admin_mdr': 0,
          'nominal_bersih': totalCost,
          'total_hpp': 0,
          'tanggal_lokal': tanggalLokal,
          'waktu_transaksi': nowIso,
          'catatan': note,
          'operator_nama': operatorNama,
          'is_void': 0,
        });

        await txn.insert('wallet_mutations', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': businessId,
          'wallet_id': walletId,
          'transaction_id': expenseTxId,
          'arah': 'KELUAR',
          'nominal': totalCost,
          'tanggal_lokal': tanggalLokal,
          'keterangan': note,
          'created_at': nowIso,
        });
      }

      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'RESTOCK_PRODUCT',
        payload: <String, dynamic>{
          'product_id': productId,
          'qty_added': qtyAdded,
          'new_stock': nextStock,
          'total_cost': totalCost,
          'expense_tx_id': expenseTxId,
        },
        operatorNama: operatorNama,
      );
    });
  }

  Future<void> adjustProductStock({
    required String businessId,
    required String productId,
    required int newStock,
    required String reason,
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'products',
        where: 'id = ?',
        whereArgs: <Object>[productId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Produk tidak ditemukan.');
      }
      final oldStock = (rows.first['stok_saat_ini'] as int?) ?? 0;

      await txn.update(
        'products',
        <String, Object?>{'stok_saat_ini': newStock},
        where: 'id = ?',
        whereArgs: <Object>[productId],
      );

      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'STOCK_OPNAME',
        payload: <String, dynamic>{
          'product_id': productId,
          'old_stock': oldStock,
          'new_stock': newStock,
          'reason': reason.trim(),
        },
        operatorNama: operatorNama,
      );
    });
  }
}
