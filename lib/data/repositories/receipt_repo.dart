import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/debt.dart';
import '../models/receipt.dart';
import 'audit_repo.dart';
import 'receipt_queries.dart';

class ReceiptRepository {
  ReceiptRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo,
       _queries = ReceiptQueries(_appDb);

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  final ReceiptQueries _queries;
  static const Uuid _uuid = Uuid();

  Future<String> _generateNomorBon(
    DatabaseExecutor txn,
    String businessId,
    String tanggalLokal,
  ) async {
    final compactDate = tanggalLokal.replaceAll('-', '');
    final prefix = 'BON-$compactDate-';
    final countRes = await txn.rawQuery(
      'SELECT COUNT(*) FROM receipts WHERE business_id = ? AND nomor_bon LIKE ?',
      <Object>[businessId, '$prefix%'],
    );
    final seq = (Sqflite.firstIntValue(countRes) ?? 0) + 1;
    return '$prefix${seq.toString().padLeft(3, '0')}';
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
    String operatorNama = 'Pemilik',
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Nota harus memiliki minimal 1 item.');
    }
    if (diskonNota < 0 || ongkir < 0 || pajak < 0) {
      throw ArgumentError('Diskon, ongkir, atau pajak tidak boleh negatif.');
    }

    final subtotal = items.fold<int>(0, (sum, item) => sum + item.lineTotal);
    final totalAkhir =
        (subtotal - diskonNota + ongkir + pajak).clamp(0, 1 << 60);

    final int actualDibayar;
    switch (statusBayar) {
      case ReceiptPaymentStatus.lunas:
        actualDibayar = totalAkhir;
      case ReceiptPaymentStatus.kasbon:
        actualDibayar = 0;
        if (contactId == null || contactId.isEmpty) {
          throw ArgumentError('Pilih kontak pelanggan untuk status KASBON.');
        }
      case ReceiptPaymentStatus.dp:
        if (dibayar <= 0 || dibayar >= totalAkhir) {
          throw ArgumentError(
            'Nominal DP harus di antara Rp 1 dan Total Akhir.',
          );
        }
        if (contactId == null || contactId.isEmpty) {
          throw ArgumentError('Pilih kontak pelanggan untuk status DP.');
        }
        actualDibayar = dibayar;
    }

    final db = await _appDb.database;
    final receiptId = _uuid.v4();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    late ReceiptWithItems created;

    await db.transaction((txn) async {
      final nomorBon = await _generateNomorBon(txn, businessId, tanggalLokal);

      await txn.insert('receipts', <String, Object?>{
        'id': receiptId,
        'nomor_bon': nomorBon,
        'business_id': businessId,
        'contact_id': contactId,
        'wallet_id': walletId,
        'subtotal': subtotal,
        'diskon': diskonNota,
        'ongkir': ongkir,
        'pajak': pajak,
        'total_akhir': totalAkhir,
        'dibayar': actualDibayar,
        'status_bayar': statusBayar.code,
        'catatan': catatan.trim(),
        'footer_note': footerNote.trim(),
        'stock_deducted': deductStock ? 1 : 0,
        'is_void': 0,
        'created_at': nowIso,
      });

      final insertedItems = <ReceiptItem>[];
      var totalHpp = 0;

      for (final draft in items) {
        final itemId = _uuid.v4();
        totalHpp += draft.qty * draft.hppSatuan;
        await txn.insert('receipt_items', <String, Object?>{
          'id': itemId,
          'receipt_id': receiptId,
          'product_id': draft.productId,
          'nama_item': draft.namaItem.trim(),
          'qty': draft.qty,
          'harga_satuan': draft.hargaSatuan,
          'diskon_item': draft.diskonItem,
          'hpp_satuan': draft.hppSatuan,
        });
        insertedItems.add(
          ReceiptItem(
            id: itemId,
            receiptId: receiptId,
            productId: draft.productId,
            namaItem: draft.namaItem.trim(),
            qty: draft.qty,
            hargaSatuan: draft.hargaSatuan,
            diskonItem: draft.diskonItem,
            hppSatuan: draft.hppSatuan,
          ),
        );

        if (deductStock && draft.productId != null) {
          await txn.rawUpdate(
            'UPDATE products SET stok_saat_ini = stok_saat_ini - ? WHERE id = ?',
            <Object>[draft.qty, draft.productId!],
          );
        }
      }

      if (actualDibayar > 0) {
        final catRows = await txn.query(
          'categories',
          where: "business_id = ? AND tipe = 'MASUK'",
          whereArgs: <Object>[businessId],
          limit: 1,
        );
        final categoryId =
            catRows.isNotEmpty ? (catRows.first['id'] as String) : null;
        final txId = _uuid.v4();
        final txNote = 'Nota $nomorBon (${statusBayar.label})';

        await txn.insert('transactions', <String, Object?>{
          'id': txId,
          'business_id': businessId,
          'wallet_id': walletId,
          'category_id': categoryId,
          'tipe': 'MASUK',
          'nominal_bruto': actualDibayar,
          'biaya_admin_mdr': 0,
          'nominal_bersih': actualDibayar,
          'total_hpp': totalHpp,
          'tanggal_lokal': tanggalLokal,
          'waktu_transaksi': nowIso,
          'catatan': txNote,
          'operator_nama': operatorNama,
          'receipt_id': receiptId,
          'is_void': 0,
        });

        await txn.insert('wallet_mutations', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': businessId,
          'wallet_id': walletId,
          'transaction_id': txId,
          'arah': 'MASUK',
          'nominal': actualDibayar,
          'tanggal_lokal': tanggalLokal,
          'keterangan': txNote,
          'created_at': nowIso,
        });
      }

      final sisaKasbon = totalAkhir - actualDibayar;
      if (sisaKasbon > 0 && contactId != null) {
        await txn.insert('debts', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': businessId,
          'contact_id': contactId,
          'jenis': DebtType.piutang.code,
          'nominal_pokok': sisaKasbon,
          'nominal_terbayar': 0,
          'tanggal_mulai': tanggalLokal,
          'tanggal_jatuh_tempo':
              (tanggalJatuhTempo != null && tanggalJatuhTempo.isNotEmpty)
                  ? tanggalJatuhTempo
                  : null,
          'status': DebtStatus.belumLunas.code,
          'receipt_id': receiptId,
          'catatan': 'Sisa Nota $nomorBon (${statusBayar.label})',
          'is_void': 0,
          'created_at': nowIso,
        });
      }

      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'CREATE_RECEIPT',
        payload: <String, dynamic>{
          'receipt_id': receiptId,
          'nomor_bon': nomorBon,
          'total_akhir': totalAkhir,
          'dibayar': actualDibayar,
          'status': statusBayar.code,
        },
        operatorNama: operatorNama,
      );

      final receipt = Receipt(
        id: receiptId,
        nomorBon: nomorBon,
        businessId: businessId,
        contactId: contactId,
        walletId: walletId,
        subtotal: subtotal,
        diskon: diskonNota,
        ongkir: ongkir,
        pajak: pajak,
        totalAkhir: totalAkhir,
        dibayar: actualDibayar,
        statusBayar: statusBayar,
        catatan: catatan.trim(),
        footerNote: footerNote.trim(),
        stockDeducted: deductStock,
        createdAt: nowIso,
      );
      created = ReceiptWithItems(receipt: receipt, items: insertedItems);
    });

    return await getReceiptWithItems(created.receipt.id) ?? created;
  }

  Future<bool> voidReceipt(
    String receiptId, {
    String reason = '',
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    var didVoid = false;

    await db.transaction((txn) async {
      final rows = await txn.query(
        'receipts',
        where: 'id = ?',
        whereArgs: <Object>[receiptId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final receipt = Receipt.fromMap(rows.first);
      if (receipt.isVoid) return;

      await txn.update(
        'receipts',
        <String, Object?>{'is_void': 1},
        where: 'id = ?',
        whereArgs: <Object>[receiptId],
      );

      if (receipt.stockDeducted) {
        final itemRows = await txn.query(
          'receipt_items',
          where: 'receipt_id = ? AND product_id IS NOT NULL',
          whereArgs: <Object>[receiptId],
        );
        for (final ir in itemRows) {
          final prodId = ir['product_id'] as String;
          final qty = (ir['qty'] as int?) ?? 0;
          if (qty > 0) {
            await txn.rawUpdate(
              'UPDATE products SET stok_saat_ini = stok_saat_ini + ? WHERE id = ?',
              <Object>[qty, prodId],
            );
          }
        }
      }

      final txRows = await txn.rawQuery(
        '''
        SELECT DISTINCT t.id, t.tanggal_lokal
        FROM transactions t
        WHERE t.is_void = 0 AND (
          t.receipt_id = ?
          OR t.id IN (
            SELECT dp.transaction_id
            FROM debt_payments dp
            INNER JOIN debts d ON d.id = dp.debt_id
            WHERE d.receipt_id = ?
          )
        )
        ''',
        <Object>[receiptId, receiptId],
      );

      for (final txRow in txRows) {
        final txId = txRow['id'] as String;
        final tgl = txRow['tanggal_lokal'] as String;

        await txn.update(
          'transactions',
          <String, Object?>{'is_void': 1},
          where: 'id = ?',
          whereArgs: <Object>[txId],
        );

        final netRows = await txn.rawQuery(
          '''
          SELECT
            wallet_id,
            SUM(CASE WHEN arah = 'MASUK' THEN nominal ELSE -nominal END) AS net
          FROM wallet_mutations
          WHERE transaction_id = ?
          GROUP BY wallet_id
          ''',
          <Object>[txId],
        );
        for (final nr in netRows) {
          final walletId = nr['wallet_id'] as String;
          final net = (nr['net'] as int?) ?? 0;
          if (net == 0) continue;
          await txn.insert('wallet_mutations', <String, Object?>{
            'id': _uuid.v4(),
            'business_id': receipt.businessId,
            'wallet_id': walletId,
            'transaction_id': txId,
            'arah': net > 0 ? 'KELUAR' : 'MASUK',
            'nominal': net.abs(),
            'tanggal_lokal': tgl,
            'keterangan': reason.trim().isEmpty
                ? 'Void Nota ${receipt.nomorBon}'
                : 'Void Nota: ${reason.trim()}',
            'created_at': nowIso,
          });
        }
      }

      await txn.update(
        'debts',
        <String, Object?>{'is_void': 1, 'nominal_terbayar': 0},
        where: 'receipt_id = ?',
        whereArgs: <Object>[receiptId],
      );

      await _auditRepo.appendLog(
        txn,
        businessId: receipt.businessId,
        action: 'VOID_RECEIPT',
        payload: <String, dynamic>{
          'receipt_id': receiptId,
          'nomor_bon': receipt.nomorBon,
          'reason': reason.trim(),
        },
        operatorNama: operatorNama,
      );

      didVoid = true;
    });

    return didVoid;
  }

  Future<ReceiptWithItems?> getReceiptWithItems(String receiptId) =>
      _queries.getReceiptWithItems(receiptId);

  Future<List<ReceiptWithItems>> getReceipts(
    String businessId, {
    String? searchQuery,
    int limit = 80,
  }) => _queries.getReceipts(
    businessId,
    searchQuery: searchQuery,
    limit: limit,
  );
}
