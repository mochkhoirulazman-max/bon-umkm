import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/transaction.dart';
import 'audit_repo.dart';
import 'transaction_queries.dart';

class TransactionRepository {
  TransactionRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo,
       _queries = TransactionQueries(_appDb);

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  final TransactionQueries _queries;
  static const Uuid _uuid = Uuid();

  Future<BonTransaction> createTransaction({
    required String businessId,
    required String walletId,
    String? categoryId,
    required TransactionType tipe,
    required int nominalBruto,
    int biayaAdminMdr = 0,
    int totalHpp = 0,
    required String tanggalLokal,
    String catatan = '',
    String? fotoNotaPath,
    String operatorNama = 'Pemilik',
    String? receiptId,
  }) async {
    if (tipe == TransactionType.transfer) {
      throw ArgumentError('Gunakan transferWallet untuk tipe TRANSFER.');
    }
    _validateAmounts(
      tipe: tipe,
      nominalBruto: nominalBruto,
      biayaAdminMdr: biayaAdminMdr,
    );

    final nominalBersih = _computeNetAmount(
      tipe: tipe,
      nominalBruto: nominalBruto,
      biayaAdminMdr: biayaAdminMdr,
    );
    final arah = _mutationDirection(tipe);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final tx = BonTransaction(
      id: _uuid.v4(),
      businessId: businessId,
      walletId: walletId,
      categoryId: categoryId,
      tipe: tipe,
      nominalBruto: nominalBruto,
      biayaAdminMdr: biayaAdminMdr,
      nominalBersih: nominalBersih,
      totalHpp: totalHpp,
      tanggalLokal: tanggalLokal,
      waktuTransaksi: nowIso,
      catatan: catatan.trim(),
      fotoNotaPath: fotoNotaPath,
      operatorNama: operatorNama,
      receiptId: receiptId,
      isVoid: false,
    );

    final db = await _appDb.database;
    await db.transaction((txn) async {
      await _insertTransactionWithMutation(
        txn,
        tx: tx,
        arah: arah,
        createdAt: nowIso,
      );
    });

    return tx;
  }

  Future<void> editTransaction({
    required String transactionId,
    required String newWalletId,
    String? newCategoryId,
    required int newNominalBruto,
    int newBiayaAdminMdr = 0,
    required String newTanggalLokal,
    required String newCatatan,
    String? newFotoNotaPath,
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: <Object>[transactionId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Transaksi tidak ditemukan.');
      }

      final oldTx = BonTransaction.fromMap(rows.first);
      if (oldTx.isVoid) {
        throw StateError('Transaksi yang sudah dibatalkan tidak bisa diedit.');
      }
      if (oldTx.tipe == TransactionType.transfer) {
        throw StateError('Transaksi pindah dompet tidak dapat diedit langsung.');
      }

      _validateAmounts(
        tipe: oldTx.tipe,
        nominalBruto: newNominalBruto,
        biayaAdminMdr: newBiayaAdminMdr,
      );

      final newNominalBersih = _computeNetAmount(
        tipe: oldTx.tipe,
        nominalBruto: newNominalBruto,
        biayaAdminMdr: newBiayaAdminMdr,
      );
      final arah = _mutationDirection(oldTx.tipe);
      final reverseArah = arah == 'MASUK' ? 'KELUAR' : 'MASUK';

      if (newWalletId == oldTx.walletId) {
        final delta = newNominalBersih - oldTx.nominalBersih;
        if (delta != 0) {
          await txn.insert('wallet_mutations', <String, Object?>{
            'id': _uuid.v4(),
            'business_id': oldTx.businessId,
            'wallet_id': newWalletId,
            'transaction_id': oldTx.id,
            'arah': delta > 0 ? arah : reverseArah,
            'nominal': delta.abs(),
            'tanggal_lokal': newTanggalLokal,
            'keterangan': 'Koreksi edit transaksi',
            'created_at': nowIso,
          });
        }
      } else {
        await txn.insert('wallet_mutations', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': oldTx.businessId,
          'wallet_id': oldTx.walletId,
          'transaction_id': oldTx.id,
          'arah': reverseArah,
          'nominal': oldTx.nominalBersih,
          'tanggal_lokal': newTanggalLokal,
          'keterangan': 'Pembalik pindah dompet saat edit',
          'created_at': nowIso,
        });
        await txn.insert('wallet_mutations', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': oldTx.businessId,
          'wallet_id': newWalletId,
          'transaction_id': oldTx.id,
          'arah': arah,
          'nominal': newNominalBersih,
          'tanggal_lokal': newTanggalLokal,
          'keterangan': 'Mutasi baru hasil edit transaksi',
          'created_at': nowIso,
        });
      }

      await txn.update(
        'transactions',
        <String, Object?>{
          'wallet_id': newWalletId,
          'category_id': newCategoryId,
          'nominal_bruto': newNominalBruto,
          'biaya_admin_mdr': newBiayaAdminMdr,
          'nominal_bersih': newNominalBersih,
          'tanggal_lokal': newTanggalLokal,
          'catatan': newCatatan.trim(),
          'foto_nota_path': newFotoNotaPath,
        },
        where: 'id = ?',
        whereArgs: <Object>[transactionId],
      );

      await _auditRepo.appendLog(
        txn,
        businessId: oldTx.businessId,
        action: 'EDIT_TRANSACTION',
        payload: <String, dynamic>{
          'tx_id': transactionId,
          'old_wallet_id': oldTx.walletId,
          'new_wallet_id': newWalletId,
          'old_bersih': oldTx.nominalBersih,
          'new_bersih': newNominalBersih,
        },
        operatorNama: operatorNama,
      );
    });
  }

  Future<bool> voidTransaction(
    String transactionId, {
    String reason = '',
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    var didVoid = false;

    await db.transaction((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: <Object>[transactionId],
        limit: 1,
      );
      if (rows.isEmpty) return;

      final tx = BonTransaction.fromMap(rows.first);
      if (tx.isVoid) return;

      await txn.update(
        'transactions',
        <String, Object?>{'is_void': 1},
        where: 'id = ?',
        whereArgs: <Object>[transactionId],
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
        <Object>[transactionId],
      );

      for (final row in netRows) {
        final walletId = row['wallet_id'] as String;
        final net = (row['net'] as int?) ?? 0;
        if (net == 0) continue;

        await txn.insert('wallet_mutations', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': tx.businessId,
          'wallet_id': walletId,
          'transaction_id': tx.id,
          'arah': net > 0 ? 'KELUAR' : 'MASUK',
          'nominal': net.abs(),
          'tanggal_lokal': tx.tanggalLokal,
          'keterangan': reason.trim().isEmpty
              ? 'Pembalik void transaksi'
              : 'Void: ${reason.trim()}',
          'created_at': nowIso,
        });
      }

      // Roll back debt payment balance if this tx was a kasbon installment
      final dpRows = await txn.query(
        'debt_payments',
        where: 'transaction_id = ?',
        whereArgs: <Object>[transactionId],
      );
      for (final dp in dpRows) {
        final debtId = dp['debt_id'] as String;
        final paidAmt = (dp['nominal'] as int?) ?? 0;
        final debtRows = await txn.query(
          'debts',
          where: 'id = ?',
          whereArgs: <Object>[debtId],
          limit: 1,
        );
        if (debtRows.isEmpty) continue;
        final pokok = (debtRows.first['nominal_pokok'] as int?) ?? 0;
        final curPaid = (debtRows.first['nominal_terbayar'] as int?) ?? 0;
        final nextPaid = (curPaid - paidAmt).clamp(0, pokok);
        final nextStatus = nextPaid <= 0
            ? 'BELUM_LUNAS'
            : (nextPaid >= pokok ? 'LUNAS' : 'CICIL');
        await txn.update(
          'debts',
          <String, Object?>{
            'nominal_terbayar': nextPaid,
            'status': nextStatus,
          },
          where: 'id = ?',
          whereArgs: <Object>[debtId],
        );
      }

      await _auditRepo.appendLog(
        txn,
        businessId: tx.businessId,
        action: 'VOID_TRANSACTION',
        payload: <String, dynamic>{
          'tx_id': transactionId,
          'tipe': tx.tipe.code,
          'nominal_bersih': tx.nominalBersih,
          'reason': reason.trim(),
        },
        operatorNama: operatorNama,
      );

      didVoid = true;
    });

    return didVoid;
  }

  Future<PeriodSummary> getPeriodSummary(
    String businessId, {
    String? startDate,
    String? endDate,
  }) => _queries.getPeriodSummary(
    businessId,
    startDate: startDate,
    endDate: endDate,
  );

  Future<List<TransactionWithMeta>> getTransactions(
    String businessId, {
    String? startDate,
    String? endDate,
    String? categoryId,
    String? searchQuery,
    String? walletId,
    bool includeVoid = false,
    int limit = 120,
  }) => _queries.getTransactions(
    businessId,
    startDate: startDate,
    endDate: endDate,
    categoryId: categoryId,
    searchQuery: searchQuery,
    walletId: walletId,
    includeVoid: includeVoid,
    limit: limit,
  );

  Future<void> _insertTransactionWithMutation(
    DatabaseExecutor txn, {
    required BonTransaction tx,
    required String arah,
    required String createdAt,
  }) async {
    await txn.insert('transactions', tx.toMap());
    await txn.insert('wallet_mutations', <String, Object?>{
      'id': _uuid.v4(),
      'business_id': tx.businessId,
      'wallet_id': tx.walletId,
      'transaction_id': tx.id,
      'arah': arah,
      'nominal': tx.nominalBersih,
      'tanggal_lokal': tx.tanggalLokal,
      'keterangan': tx.catatan,
      'created_at': createdAt,
    });
  }

  void _validateAmounts({
    required TransactionType tipe,
    required int nominalBruto,
    required int biayaAdminMdr,
  }) {
    if (nominalBruto <= 0) {
      throw ArgumentError('Nominal transaksi harus lebih dari 0.');
    }
    if (biayaAdminMdr < 0) {
      throw ArgumentError('Biaya layanan/MDR tidak boleh negatif.');
    }
    if (tipe == TransactionType.masuk && biayaAdminMdr >= nominalBruto) {
      throw ArgumentError('Biaya MDR harus lebih kecil dari nominal bruto.');
    }
  }

  int _computeNetAmount({
    required TransactionType tipe,
    required int nominalBruto,
    required int biayaAdminMdr,
  }) {
    switch (tipe) {
      case TransactionType.masuk:
        return nominalBruto - biayaAdminMdr;
      case TransactionType.keluar:
        return nominalBruto + biayaAdminMdr;
      case TransactionType.prive:
      case TransactionType.modal:
      case TransactionType.transfer:
        return nominalBruto;
    }
  }

  String _mutationDirection(TransactionType tipe) {
    switch (tipe) {
      case TransactionType.masuk:
      case TransactionType.modal:
        return 'MASUK';
      case TransactionType.keluar:
      case TransactionType.prive:
      case TransactionType.transfer:
        return 'KELUAR';
    }
  }
}
