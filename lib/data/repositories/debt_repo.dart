import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/debt.dart';
import 'audit_repo.dart';
import 'debt_queries.dart';

class DebtRepository {
  DebtRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo,
       _queries = DebtQueries(_appDb);

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  final DebtQueries _queries;
  static const Uuid _uuid = Uuid();

  Future<DebtSummary> getDebtSummary(
    String businessId, {
    required String todayYmd,
  }) => _queries.getDebtSummary(businessId, todayYmd: todayYmd);

  Future<List<DebtWithContact>> getDebts(
    String businessId, {
    DebtType? jenis,
    bool onlyPaid = false,
    bool onlyDueOrOverdue = false,
    String? todayYmd,
    String? searchQuery,
  }) => _queries.getDebts(
    businessId,
    jenis: jenis,
    onlyPaid: onlyPaid,
    onlyDueOrOverdue: onlyDueOrOverdue,
    todayYmd: todayYmd,
    searchQuery: searchQuery,
  );

  Future<List<DebtPayment>> getDebtPayments(String debtId) =>
      _queries.getDebtPayments(debtId);

  Future<Debt> createDebt({
    required String businessId,
    required String contactId,
    required DebtType jenis,
    required int nominalPokok,
    required String tanggalMulai,
    String? tanggalJatuhTempo,
    String catatan = '',
    String operatorNama = 'Pemilik',
  }) async {
    if (nominalPokok <= 0) {
      throw ArgumentError('Nominal kasbon harus lebih dari 0.');
    }
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final debt = Debt(
      id: _uuid.v4(),
      businessId: businessId,
      contactId: contactId,
      jenis: jenis,
      nominalPokok: nominalPokok,
      nominalTerbayar: 0,
      tanggalMulai: tanggalMulai,
      tanggalJatuhTempo:
          (tanggalJatuhTempo != null && tanggalJatuhTempo.isNotEmpty)
              ? tanggalJatuhTempo
              : null,
      status: DebtStatus.belumLunas,
      catatan: catatan.trim(),
      createdAt: nowIso,
    );

    await db.transaction((txn) async {
      await txn.insert('debts', debt.toMap());
      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'CREATE_DEBT',
        payload: <String, dynamic>{
          'debt_id': debt.id,
          'contact_id': contactId,
          'jenis': jenis.code,
          'nominal_pokok': nominalPokok,
        },
        operatorNama: operatorNama,
      );
    });
    return debt;
  }

  Future<DebtPayment> payDebt({
    required String debtId,
    required String walletId,
    required int nominal,
    required String tanggalLokal,
    String catatan = '',
    String operatorNama = 'Pemilik',
  }) async {
    if (nominal <= 0) {
      throw ArgumentError('Nominal pembayaran harus lebih dari 0.');
    }

    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    late DebtPayment createdPayment;

    await db.transaction((txn) async {
      final rows = await txn.rawQuery(
        '''
        SELECT d.*, c.nama AS contact_name
        FROM debts d
        INNER JOIN contacts c ON c.id = d.contact_id
        WHERE d.id = ?
        LIMIT 1
        ''',
        <Object>[debtId],
      );
      if (rows.isEmpty) {
        throw StateError('Catatan kasbon tidak ditemukan.');
      }
      final debt = Debt.fromMap(rows.first);
      final contactName = (rows.first['contact_name'] as String?) ?? 'Kontak';
      if (debt.isVoid) {
        throw StateError('Kasbon yang sudah di-void tidak dapat dibayar.');
      }
      if (nominal > debt.sisaKasbon) {
        throw ArgumentError('Pembayaran melebihi sisa kasbon.');
      }

      final isPiutang = debt.jenis == DebtType.piutang;
      final txType = isPiutang ? 'MASUK' : 'KELUAR';
      final catRows = await txn.query(
        'categories',
        where: 'business_id = ? AND tipe = ?',
        whereArgs: <Object>[debt.businessId, txType],
        limit: 1,
      );
      final categoryId =
          catRows.isNotEmpty ? (catRows.first['id'] as String) : null;

      final txNote = catatan.trim().isEmpty
          ? '${isPiutang ? 'Pelunasan/Cicilan Piutang' : 'Bayar Utang'} ($contactName)'
          : '${isPiutang ? 'Cicilan' : 'Bayar Utang'} $contactName • ${catatan.trim()}';

      final txId = _uuid.v4();
      await txn.insert('transactions', <String, Object?>{
        'id': txId,
        'business_id': debt.businessId,
        'wallet_id': walletId,
        'category_id': categoryId,
        'tipe': txType,
        'nominal_bruto': nominal,
        'biaya_admin_mdr': 0,
        'nominal_bersih': nominal,
        'total_hpp': 0,
        'tanggal_lokal': tanggalLokal,
        'waktu_transaksi': nowIso,
        'catatan': txNote,
        'operator_nama': operatorNama,
        'receipt_id': debt.receiptId,
        'is_void': 0,
      });

      await txn.insert('wallet_mutations', <String, Object?>{
        'id': _uuid.v4(),
        'business_id': debt.businessId,
        'wallet_id': walletId,
        'transaction_id': txId,
        'arah': txType,
        'nominal': nominal,
        'tanggal_lokal': tanggalLokal,
        'keterangan': txNote,
        'created_at': nowIso,
      });

      final paymentId = _uuid.v4();
      await txn.insert('debt_payments', <String, Object?>{
        'id': paymentId,
        'debt_id': debtId,
        'transaction_id': txId,
        'wallet_id': walletId,
        'nominal': nominal,
        'tanggal_lokal': tanggalLokal,
        'catatan': catatan.trim(),
        'created_at': nowIso,
      });

      final newPaid = debt.nominalTerbayar + nominal;
      final newStatus =
          newPaid >= debt.nominalPokok ? DebtStatus.lunas : DebtStatus.cicil;

      await txn.update(
        'debts',
        <String, Object?>{
          'nominal_terbayar': newPaid,
          'status': newStatus.code,
        },
        where: 'id = ?',
        whereArgs: <Object>[debtId],
      );

      await _auditRepo.appendLog(
        txn,
        businessId: debt.businessId,
        action: 'PAY_DEBT',
        payload: <String, dynamic>{
          'debt_id': debtId,
          'payment_id': paymentId,
          'tx_id': txId,
          'nominal': nominal,
          'new_status': newStatus.code,
        },
        operatorNama: operatorNama,
      );

      createdPayment = DebtPayment(
        id: paymentId,
        debtId: debtId,
        transactionId: txId,
        walletId: walletId,
        walletName: '',
        nominal: nominal,
        tanggalLokal: tanggalLokal,
        catatan: catatan.trim(),
        createdAt: nowIso,
      );
    });

    return createdPayment;
  }

  Future<void> voidDebtPayment(
    String paymentId, {
    String reason = '',
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final dpRows = await txn.query(
        'debt_payments',
        where: 'id = ?',
        whereArgs: <Object>[paymentId],
        limit: 1,
      );
      if (dpRows.isEmpty) return;

      final txId = dpRows.first['transaction_id'] as String;
      final debtId = dpRows.first['debt_id'] as String;
      final paidAmt = (dpRows.first['nominal'] as int?) ?? 0;

      await _reverseTransactionInTxn(
        txn,
        txId: txId,
        nowIso: nowIso,
        reason: reason.isEmpty ? 'Void cicilan kasbon' : reason,
      );

      final debtRows = await txn.query(
        'debts',
        where: 'id = ?',
        whereArgs: <Object>[debtId],
        limit: 1,
      );
      if (debtRows.isNotEmpty) {
        final debt = Debt.fromMap(debtRows.first);
        final nextPaid =
            (debt.nominalTerbayar - paidAmt).clamp(0, debt.nominalPokok);
        final nextStatus = nextPaid <= 0
            ? DebtStatus.belumLunas
            : (nextPaid >= debt.nominalPokok
                ? DebtStatus.lunas
                : DebtStatus.cicil);

        await txn.update(
          'debts',
          <String, Object?>{
            'nominal_terbayar': nextPaid,
            'status': nextStatus.code,
          },
          where: 'id = ?',
          whereArgs: <Object>[debtId],
        );

        await _auditRepo.appendLog(
          txn,
          businessId: debt.businessId,
          action: 'VOID_DEBT_PAYMENT',
          payload: <String, dynamic>{
            'payment_id': paymentId,
            'debt_id': debtId,
            'tx_id': txId,
            'nominal': paidAmt,
          },
          operatorNama: operatorNama,
        );
      }
    });
  }

  Future<void> voidDebt(
    String debtId, {
    String reason = '',
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await db.transaction((txn) async {
      final rows = await txn.query(
        'debts',
        where: 'id = ?',
        whereArgs: <Object>[debtId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final debt = Debt.fromMap(rows.first);
      if (debt.isVoid) return;

      final payments = await txn.query(
        'debt_payments',
        where: 'debt_id = ?',
        whereArgs: <Object>[debtId],
      );
      for (final p in payments) {
        final txId = p['transaction_id'] as String;
        await _reverseTransactionInTxn(
          txn,
          txId: txId,
          nowIso: nowIso,
          reason: reason.isEmpty ? 'Void kasbon' : reason,
        );
      }

      await txn.update(
        'debts',
        <String, Object?>{'is_void': 1, 'nominal_terbayar': 0},
        where: 'id = ?',
        whereArgs: <Object>[debtId],
      );

      await _auditRepo.appendLog(
        txn,
        businessId: debt.businessId,
        action: 'VOID_DEBT',
        payload: <String, dynamic>{
          'debt_id': debtId,
          'nominal_pokok': debt.nominalPokok,
          'reason': reason.trim(),
        },
        operatorNama: operatorNama,
      );
    });
  }

  Future<void> _reverseTransactionInTxn(
    DatabaseExecutor txn, {
    required String txId,
    required String nowIso,
    required String reason,
  }) async {
    final txRows = await txn.query(
      'transactions',
      where: 'id = ?',
      whereArgs: <Object>[txId],
      limit: 1,
    );
    if (txRows.isEmpty) return;
    if (((txRows.first['is_void'] as int?) ?? 0) == 1) return;

    final businessId = txRows.first['business_id'] as String;
    final tgl = txRows.first['tanggal_lokal'] as String;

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

    for (final r in netRows) {
      final walletId = r['wallet_id'] as String;
      final net = (r['net'] as int?) ?? 0;
      if (net == 0) continue;
      await txn.insert('wallet_mutations', <String, Object?>{
        'id': _uuid.v4(),
        'business_id': businessId,
        'wallet_id': walletId,
        'transaction_id': txId,
        'arah': net > 0 ? 'KELUAR' : 'MASUK',
        'nominal': net.abs(),
        'tanggal_lokal': tgl,
        'keterangan': reason,
        'created_at': nowIso,
      });
    }
  }
}
