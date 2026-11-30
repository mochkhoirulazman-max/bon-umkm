import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/opname.dart';
import 'audit_repo.dart';
import 'wallet_repo.dart';

class OpnameRepository {
  OpnameRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo;

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  static const Uuid _uuid = Uuid();

  Future<CashOpname> saveCashOpname({
    required String businessId,
    required String walletId,
    required String tanggalLokal,
    required Map<int, int> counts,
    required bool createAdjustment,
    String catatan = '',
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    final opnameId = _uuid.v4();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    var saldoFisik = 0;
    final jsonMap = <String, int>{};
    for (final entry in counts.entries) {
      final qty = entry.value < 0 ? 0 : entry.value;
      saldoFisik += entry.key * qty;
      jsonMap[entry.key.toString()] = qty;
    }

    late CashOpname result;

    await db.transaction((txn) async {
      final saldoSistem = await WalletRepository.queryWalletBalance(
        txn,
        walletId,
      );
      final selisih = saldoFisik - saldoSistem;
      String? adjustmentTxId;

      if (createAdjustment && selisih != 0) {
        adjustmentTxId = _uuid.v4();
        final isSurplus = selisih > 0;
        final absSelisih = selisih.abs();
        final txType = isSurplus ? 'MASUK' : 'KELUAR';
        final catName = isSurplus
            ? 'Penyesuaian Opname (+)'
            : 'Penyesuaian Opname (-)';

        final catRows = await txn.query(
          'categories',
          where: 'business_id = ? AND nama = ?',
          whereArgs: <Object>[businessId, catName],
          limit: 1,
        );
        final categoryId = catRows.isNotEmpty
            ? (catRows.first['id'] as String)
            : null;

        final adjNote = catatan.trim().isEmpty
            ? 'Penyesuaian Cash Opname ($tanggalLokal)'
            : 'Opname: ${catatan.trim()}';

        await txn.insert('transactions', <String, Object?>{
          'id': adjustmentTxId,
          'business_id': businessId,
          'wallet_id': walletId,
          'category_id': categoryId,
          'tipe': txType,
          'nominal_bruto': absSelisih,
          'biaya_admin_mdr': 0,
          'nominal_bersih': absSelisih,
          'total_hpp': 0,
          'tanggal_lokal': tanggalLokal,
          'waktu_transaksi': nowIso,
          'catatan': adjNote,
          'operator_nama': operatorNama,
          'is_void': 0,
        });

        await txn.insert('wallet_mutations', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': businessId,
          'wallet_id': walletId,
          'transaction_id': adjustmentTxId,
          'arah': txType,
          'nominal': absSelisih,
          'tanggal_lokal': tanggalLokal,
          'keterangan': adjNote,
          'created_at': nowIso,
        });
      }

      await txn.insert('cash_opnames', <String, Object?>{
        'id': opnameId,
        'business_id': businessId,
        'wallet_id': walletId,
        'tanggal_lokal': tanggalLokal,
        'saldo_sistem': saldoSistem,
        'saldo_fisik': saldoFisik,
        'selisih': selisih,
        'rincian_pecahan_json': jsonEncode(jsonMap),
        'adjustment_tx_id': adjustmentTxId,
        'catatan': catatan.trim(),
        'operator_nama': operatorNama,
        'created_at': nowIso,
      });

      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'CASH_OPNAME',
        payload: <String, dynamic>{
          'opname_id': opnameId,
          'wallet_id': walletId,
          'saldo_sistem': saldoSistem,
          'saldo_fisik': saldoFisik,
          'selisih': selisih,
          'adjustment_tx_id': adjustmentTxId,
        },
        operatorNama: operatorNama,
      );

      result = CashOpname(
        id: opnameId,
        businessId: businessId,
        walletId: walletId,
        tanggalLokal: tanggalLokal,
        saldoSistem: saldoSistem,
        saldoFisik: saldoFisik,
        selisih: selisih,
        rincianPecahan: counts,
        adjustmentTxId: adjustmentTxId,
        catatan: catatan.trim(),
        operatorNama: operatorNama,
        createdAt: nowIso,
      );
    });

    return result;
  }

  Future<List<CashOpname>> getOpnameHistory(
    String businessId, {
    int limit = 30,
  }) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'cash_opnames',
      where: 'business_id = ?',
      whereArgs: <Object>[businessId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(CashOpname.fromMap).toList();
  }
}
