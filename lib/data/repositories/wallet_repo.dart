import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/wallet.dart';
import 'audit_repo.dart';

class WalletRepository {
  WalletRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo;

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  static const Uuid _uuid = Uuid();

  Future<List<WalletWithBalance>> getWalletsWithBalances(
    String businessId, {
    bool includeArchived = false,
  }) async {
    final db = await _appDb.database;
    final activeFilter = includeArchived ? '' : 'AND w.is_active = 1';
    final rows = await db.rawQuery(
      '''
      SELECT
        w.*,
        COALESCE(SUM(CASE WHEN m.arah = 'MASUK' THEN m.nominal ELSE 0 END), 0) AS total_masuk,
        COALESCE(SUM(CASE WHEN m.arah = 'KELUAR' THEN m.nominal ELSE 0 END), 0) AS total_keluar
      FROM wallets w
      LEFT JOIN wallet_mutations m ON m.wallet_id = w.id
      WHERE w.business_id = ? $activeFilter
      GROUP BY w.id
      ORDER BY w.is_default DESC, w.created_at ASC
      ''',
      <Object>[businessId],
    );

    return rows.map((row) {
      final wallet = Wallet.fromMap(row);
      final masuk = (row['total_masuk'] as int?) ?? 0;
      final keluar = (row['total_keluar'] as int?) ?? 0;
      return WalletWithBalance(
        wallet: wallet,
        saldoAkhir: wallet.saldoAwal + masuk - keluar,
        totalMutasiMasuk: masuk,
        totalMutasiKeluar: keluar,
      );
    }).toList();
  }

  static Future<int> queryWalletBalance(
    DatabaseExecutor executor,
    String walletId,
  ) async {
    final rows = await executor.rawQuery(
      '''
      SELECT
        w.saldo_awal + COALESCE(
          SUM(
            CASE
              WHEN m.arah = 'MASUK' THEN m.nominal
              WHEN m.arah = 'KELUAR' THEN -m.nominal
              ELSE 0
            END
          ),
          0
        ) AS saldo
      FROM wallets w
      LEFT JOIN wallet_mutations m ON m.wallet_id = w.id
      WHERE w.id = ?
      GROUP BY w.id
      ''',
      <Object>[walletId],
    );
    if (rows.isEmpty) {
      throw StateError('Dompet tidak ditemukan.');
    }
    return (rows.first['saldo'] as int?) ?? 0;
  }

  /// Sum of Saldo(W_k) across all wallets of the business via SQL aggregation.
  Future<int> getTotalKas(String businessId) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(sub.saldo), 0) AS total_kas
      FROM (
        SELECT
          w.saldo_awal + COALESCE(
            SUM(
              CASE
                WHEN m.arah = 'MASUK' THEN m.nominal
                WHEN m.arah = 'KELUAR' THEN -m.nominal
                ELSE 0
              END
            ),
            0
          ) AS saldo
        FROM wallets w
        LEFT JOIN wallet_mutations m ON m.wallet_id = w.id
        WHERE w.business_id = ?
        GROUP BY w.id
      ) sub
      ''',
      <Object>[businessId],
    );
    return (rows.first['total_kas'] as int?) ?? 0;
  }

  /// Independent SQL check of SUM(saldo_awal) + SUM(wallet_mutations).
  Future<int> getTotalMutasiCheck(String businessId) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        (SELECT COALESCE(SUM(saldo_awal), 0) FROM wallets WHERE business_id = ?) +
        (SELECT COALESCE(
          SUM(CASE WHEN arah = 'MASUK' THEN nominal ELSE -nominal END),
          0
        ) FROM wallet_mutations WHERE business_id = ?) AS total_mutasi
      ''',
      <Object>[businessId, businessId],
    );
    return (rows.first['total_mutasi'] as int?) ?? 0;
  }

  Future<Wallet> createWallet({
    required String businessId,
    required String nama,
    required WalletType tipe,
    int saldoAwal = 0,
    String operatorNama = 'Pemilik',
  }) async {
    if (nama.trim().isEmpty) {
      throw ArgumentError('Nama dompet tidak boleh kosong.');
    }
    if (saldoAwal < 0) {
      throw ArgumentError('Saldo awal tidak boleh negatif.');
    }

    final db = await _appDb.database;
    final wallet = Wallet(
      id: _uuid.v4(),
      businessId: businessId,
      nama: nama.trim(),
      tipe: tipe,
      saldoAwal: saldoAwal,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );

    await db.transaction((txn) async {
      await txn.insert('wallets', wallet.toMap());
      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'CREATE_WALLET',
        payload: <String, dynamic>{
          'wallet_id': wallet.id,
          'nama': wallet.nama,
          'tipe': wallet.tipe.code,
          'saldo_awal': saldoAwal,
        },
        operatorNama: operatorNama,
      );
    });
    return wallet;
  }

  Future<void> updateWalletName({
    required String walletId,
    required String nama,
  }) async {
    if (nama.trim().isEmpty) {
      throw ArgumentError('Nama dompet tidak boleh kosong.');
    }
    final db = await _appDb.database;
    await db.update(
      'wallets',
      <String, Object?>{'nama': nama.trim()},
      where: 'id = ?',
      whereArgs: <Object>[walletId],
    );
  }

  Future<void> archiveWallet({
    required String walletId,
    bool forceZeroAdjust = false,
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      final walletRows = await txn.query(
        'wallets',
        where: 'id = ?',
        whereArgs: <Object>[walletId],
        limit: 1,
      );
      if (walletRows.isEmpty) {
        throw StateError('Dompet tidak ditemukan.');
      }
      final wallet = Wallet.fromMap(walletRows.first);
      if (wallet.isDefault) {
        throw StateError('Dompet utama tidak dapat diarsipkan.');
      }

      final balance = await queryWalletBalance(txn, walletId);
      if (balance != 0 && !forceZeroAdjust) {
        throw StateError(
          'Dompet masih memiliki saldo. Kosongkan atau konfirmasi penyesuaian.',
        );
      }

      if (balance != 0 && forceZeroAdjust) {
        final nowIso = DateTime.now().toUtc().toIso8601String();
        final today = nowIso.substring(0, 10);
        final txId = _uuid.v4();
        final isPositive = balance > 0;
        final absAmt = balance.abs();
        await txn.insert('transactions', <String, Object?>{
          'id': txId,
          'business_id': wallet.businessId,
          'wallet_id': walletId,
          'tipe': isPositive ? 'KELUAR' : 'MASUK',
          'nominal_bruto': absAmt,
          'biaya_admin_mdr': 0,
          'nominal_bersih': absAmt,
          'total_hpp': 0,
          'tanggal_lokal': today,
          'waktu_transaksi': nowIso,
          'catatan': 'Penyesuaian arsip dompet ${wallet.nama}',
          'operator_nama': operatorNama,
          'is_void': 0,
        });
        await txn.insert('wallet_mutations', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': wallet.businessId,
          'wallet_id': walletId,
          'transaction_id': txId,
          'arah': isPositive ? 'KELUAR' : 'MASUK',
          'nominal': absAmt,
          'tanggal_lokal': today,
          'keterangan': 'Penyeimbang arsip dompet',
          'created_at': nowIso,
        });
      }

      await txn.update(
        'wallets',
        <String, Object?>{'is_active': 0},
        where: 'id = ?',
        whereArgs: <Object>[walletId],
      );

      await _auditRepo.appendLog(
        txn,
        businessId: wallet.businessId,
        action: 'ARCHIVE_WALLET',
        payload: <String, dynamic>{
          'wallet_id': walletId,
          'balance_at_archive': balance,
        },
        operatorNama: operatorNama,
      );
    });
  }

  Future<String> transferWallet({
    required String businessId,
    required String sourceWalletId,
    required String targetWalletId,
    required int nominal,
    int biayaAdmin = 0,
    required String tanggalLokal,
    String catatan = '',
    String operatorNama = 'Pemilik',
  }) async {
    if (nominal <= 0) {
      throw ArgumentError('Nominal transfer harus lebih dari 0.');
    }
    if (biayaAdmin < 0) {
      throw ArgumentError('Biaya admin tidak boleh negatif.');
    }
    if (sourceWalletId == targetWalletId) {
      throw ArgumentError('Dompet asal dan tujuan harus berbeda.');
    }

    final db = await _appDb.database;
    final txId = _uuid.v4();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final note = catatan.trim().isEmpty
        ? 'Pindah saldo antar dompet'
        : catatan.trim();

    await db.transaction((txn) async {
      await txn.insert('transactions', <String, Object?>{
        'id': txId,
        'business_id': businessId,
        'wallet_id': sourceWalletId,
        'target_wallet_id': targetWalletId,
        'category_id': null,
        'tipe': 'TRANSFER',
        'nominal_bruto': nominal,
        'biaya_admin_mdr': biayaAdmin,
        'nominal_bersih': nominal,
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
        'wallet_id': sourceWalletId,
        'transaction_id': txId,
        'arah': 'KELUAR',
        'nominal': nominal + biayaAdmin,
        'tanggal_lokal': tanggalLokal,
        'keterangan': biayaAdmin > 0
            ? '$note (termasuk admin Rp $biayaAdmin)'
            : note,
        'created_at': nowIso,
      });

      await txn.insert('wallet_mutations', <String, Object?>{
        'id': _uuid.v4(),
        'business_id': businessId,
        'wallet_id': targetWalletId,
        'transaction_id': txId,
        'arah': 'MASUK',
        'nominal': nominal,
        'tanggal_lokal': tanggalLokal,
        'keterangan': note,
        'created_at': nowIso,
      });

      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'TRANSFER_WALLET',
        payload: <String, dynamic>{
          'tx_id': txId,
          'source_wallet_id': sourceWalletId,
          'target_wallet_id': targetWalletId,
          'nominal': nominal,
          'biaya_admin': biayaAdmin,
        },
        operatorNama: operatorNama,
      );
    });

    return txId;
  }
}
