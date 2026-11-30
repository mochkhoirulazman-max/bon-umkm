import '../database/app_database.dart';
import '../models/transaction.dart';

class TransactionQueries {
  const TransactionQueries(this._appDb);

  final AppDatabase _appDb;

  Future<PeriodSummary> getPeriodSummary(
    String businessId, {
    String? startDate,
    String? endDate,
  }) async {
    final db = await _appDb.database;
    final whereParts = <String>['t.business_id = ?', 't.is_void = 0'];
    final args = <Object>[businessId];

    if (startDate != null) {
      whereParts.add('t.tanggal_lokal >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      whereParts.add('t.tanggal_lokal <= ?');
      args.add(endDate);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN t.tipe = 'MASUK' THEN t.nominal_bruto ELSE 0 END), 0) AS omzet_bruto,
        COALESCE(SUM(CASE WHEN t.tipe = 'MASUK' THEN t.biaya_admin_mdr ELSE 0 END), 0) AS total_mdr,
        COALESCE(SUM(
          CASE
            WHEN t.tipe = 'KELUAR' AND c.kelompok_akuntansi = 'HPP' THEN t.nominal_bersih
            WHEN t.tipe = 'MASUK' THEN t.total_hpp
            ELSE 0
          END
        ), 0) AS total_hpp,
        COALESCE(SUM(
          CASE
            WHEN t.tipe = 'KELUAR' AND COALESCE(c.kelompok_akuntansi, 'OPERASIONAL') != 'HPP'
            THEN t.nominal_bersih
            ELSE 0
          END
        ), 0) AS beban_operasional,
        COALESCE(SUM(CASE WHEN t.tipe = 'PRIVE' THEN t.nominal_bersih ELSE 0 END), 0) AS total_prive,
        COALESCE(SUM(CASE WHEN t.tipe = 'MODAL' THEN t.nominal_bersih ELSE 0 END), 0) AS total_modal,
        COUNT(*) AS jumlah_transaksi
      FROM transactions t
      LEFT JOIN categories c ON c.id = t.category_id
      WHERE ${whereParts.join(' AND ')}
      ''',
      args,
    );

    final row = rows.first;
    return PeriodSummary(
      omzetBruto: (row['omzet_bruto'] as int?) ?? 0,
      totalMdr: (row['total_mdr'] as int?) ?? 0,
      totalHpp: (row['total_hpp'] as int?) ?? 0,
      bebanOperasional: (row['beban_operasional'] as int?) ?? 0,
      totalPrive: (row['total_prive'] as int?) ?? 0,
      totalModal: (row['total_modal'] as int?) ?? 0,
      jumlahTransaksi: (row['jumlah_transaksi'] as int?) ?? 0,
    );
  }

  Future<List<TransactionWithMeta>> getTransactions(
    String businessId, {
    String? startDate,
    String? endDate,
    String? categoryId,
    String? searchQuery,
    String? walletId,
    bool includeVoid = false,
    int limit = 120,
  }) async {
    final db = await _appDb.database;
    final whereParts = <String>['t.business_id = ?'];
    final args = <Object>[businessId];

    if (!includeVoid) {
      whereParts.add('t.is_void = 0');
    }
    if (startDate != null) {
      whereParts.add('t.tanggal_lokal >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      whereParts.add('t.tanggal_lokal <= ?');
      args.add(endDate);
    }
    if (categoryId != null && categoryId.isNotEmpty) {
      whereParts.add('t.category_id = ?');
      args.add(categoryId);
    }
    if (walletId != null && walletId.isNotEmpty) {
      whereParts.add('(t.wallet_id = ? OR t.target_wallet_id = ?)');
      args.add(walletId);
      args.add(walletId);
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final like = '%${searchQuery.trim().toLowerCase()}%';
      whereParts.add(
        '(LOWER(t.catatan) LIKE ? OR LOWER(COALESCE(c.nama, \'\')) LIKE ? '
        'OR LOWER(w.nama) LIKE ?)',
      );
      args.add(like);
      args.add(like);
      args.add(like);
    }

    args.add(limit);

    final rows = await db.rawQuery(
      '''
      SELECT
        t.*,
        w.nama AS wallet_name,
        tw.nama AS target_wallet_name,
        c.nama AS category_name,
        c.color_hex AS category_color_hex,
        c.kelompok_akuntansi AS category_group
      FROM transactions t
      LEFT JOIN wallets w ON w.id = t.wallet_id
      LEFT JOIN wallets tw ON tw.id = t.target_wallet_id
      LEFT JOIN categories c ON c.id = t.category_id
      WHERE ${whereParts.join(' AND ')}
      ORDER BY t.tanggal_lokal DESC, t.waktu_transaksi DESC
      LIMIT ?
      ''',
      args,
    );

    return rows.map((row) {
      return TransactionWithMeta(
        tx: BonTransaction.fromMap(row),
        walletName: (row['wallet_name'] as String?) ?? 'Dompet',
        targetWalletName: row['target_wallet_name'] as String?,
        categoryName: row['category_name'] as String?,
        categoryColorHex: row['category_color_hex'] as String?,
        categoryGroup: row['category_group'] as String?,
      );
    }).toList();
  }
}
