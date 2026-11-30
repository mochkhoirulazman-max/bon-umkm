import '../database/app_database.dart';
import '../models/debt.dart';

class DebtQueries {
  const DebtQueries(this._appDb);

  final AppDatabase _appDb;

  Future<DebtSummary> getDebtSummary(
    String businessId, {
    required String todayYmd,
  }) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN jenis = 'PIUTANG' AND status != 'LUNAS'
          THEN (nominal_pokok - nominal_terbayar) ELSE 0 END), 0) AS total_piutang,
        COALESCE(SUM(CASE WHEN jenis = 'UTANG' AND status != 'LUNAS'
          THEN (nominal_pokok - nominal_terbayar) ELSE 0 END), 0) AS total_utang,
        COALESCE(SUM(CASE WHEN jenis = 'PIUTANG' AND status != 'LUNAS'
          THEN 1 ELSE 0 END), 0) AS cnt_piutang,
        COALESCE(SUM(CASE WHEN jenis = 'UTANG' AND status != 'LUNAS'
          THEN 1 ELSE 0 END), 0) AS cnt_utang,
        COALESCE(SUM(CASE WHEN status != 'LUNAS'
          AND tanggal_jatuh_tempo IS NOT NULL
          AND tanggal_jatuh_tempo != ''
          AND tanggal_jatuh_tempo <= ?
          THEN 1 ELSE 0 END), 0) AS cnt_due
      FROM debts
      WHERE business_id = ? AND is_void = 0
      ''',
      <Object>[todayYmd, businessId],
    );
    final r = rows.first;
    return DebtSummary(
      totalPiutangAktif: (r['total_piutang'] as int?) ?? 0,
      totalUtangAktif: (r['total_utang'] as int?) ?? 0,
      countPiutangAktif: (r['cnt_piutang'] as int?) ?? 0,
      countUtangAktif: (r['cnt_utang'] as int?) ?? 0,
      countJatuhTempo: (r['cnt_due'] as int?) ?? 0,
    );
  }

  Future<List<DebtWithContact>> getDebts(
    String businessId, {
    DebtType? jenis,
    bool onlyPaid = false,
    bool onlyDueOrOverdue = false,
    String? todayYmd,
    String? searchQuery,
  }) async {
    final db = await _appDb.database;
    final where = <String>['d.business_id = ?', 'd.is_void = 0'];
    final args = <Object>[businessId];

    if (onlyPaid) {
      where.add("d.status = 'LUNAS'");
    } else {
      where.add("d.status != 'LUNAS'");
      if (jenis != null) {
        where.add('d.jenis = ?');
        args.add(jenis.code);
      }
    }

    if (onlyDueOrOverdue && todayYmd != null) {
      where.add(
        "d.tanggal_jatuh_tempo IS NOT NULL AND d.tanggal_jatuh_tempo != '' "
        'AND d.tanggal_jatuh_tempo <= ?',
      );
      args.add(todayYmd);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final like = '%${searchQuery.trim().toLowerCase()}%';
      where.add(
        '(LOWER(c.nama) LIKE ? OR LOWER(d.catatan) LIKE ?)',
      );
      args.add(like);
      args.add(like);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        d.*,
        c.nama AS contact_name,
        c.no_wa AS contact_wa,
        c.is_active AS contact_active
      FROM debts d
      INNER JOIN contacts c ON c.id = d.contact_id
      WHERE ${where.join(' AND ')}
      ORDER BY
        CASE WHEN d.tanggal_jatuh_tempo IS NULL OR d.tanggal_jatuh_tempo = '' THEN 1 ELSE 0 END ASC,
        d.tanggal_jatuh_tempo ASC,
        d.created_at DESC
      ''',
      args,
    );

    return rows.map((row) {
      return DebtWithContact(
        debt: Debt.fromMap(row),
        contactName: (row['contact_name'] as String?) ?? 'Kontak',
        contactWa: (row['contact_wa'] as String?) ?? '',
        contactIsActive: ((row['contact_active'] as int?) ?? 1) == 1,
      );
    }).toList();
  }

  Future<List<DebtPayment>> getDebtPayments(String debtId) async {
    final db = await _appDb.database;
    final rows = await db.rawQuery(
      '''
      SELECT dp.*, w.nama AS wallet_name
      FROM debt_payments dp
      INNER JOIN transactions t ON t.id = dp.transaction_id
      LEFT JOIN wallets w ON w.id = dp.wallet_id
      WHERE dp.debt_id = ? AND t.is_void = 0
      ORDER BY dp.tanggal_lokal DESC, dp.created_at DESC
      ''',
      <Object>[debtId],
    );
    return rows.map(DebtPayment.fromMap).toList();
  }
}
