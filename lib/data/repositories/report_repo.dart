import '../database/app_database.dart';
import '../models/business.dart';
import '../models/report_models.dart';
import 'report_export_queries.dart';
import 'report_queries.dart';

class ReportRepository {
  ReportRepository(this._appDb);

  final AppDatabase _appDb;

  Future<ProfitLossReport> getProfitLoss(
    String businessId, {
    String? startDate,
    String? endDate,
  }) async {
    final db = await _appDb.database;
    final where = <String>['t.business_id = ?', 't.is_void = 0'];
    final args = <Object>[businessId];
    if (startDate != null) {
      where.add('t.tanggal_lokal >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      where.add('t.tanggal_lokal <= ?');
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
        ), 0) AS beban_operasional
      FROM transactions t
      LEFT JOIN categories c ON c.id = t.category_id
      WHERE ${where.join(' AND ')}
      ''',
      args,
    );

    final recWhere = <String>['business_id = ?', 'is_void = 0'];
    final recArgs = <Object>[businessId];
    if (startDate != null) {
      recWhere.add('substr(created_at, 1, 10) >= ?');
      recArgs.add(startDate);
    }
    if (endDate != null) {
      recWhere.add('substr(created_at, 1, 10) <= ?');
      recArgs.add(endDate);
    }
    final discRows = await db.rawQuery(
      'SELECT COALESCE(SUM(diskon), 0) AS total_disc FROM receipts WHERE ${recWhere.join(' AND ')}',
      recArgs,
    );

    final breakdown = await ReportQueries.getExpenseBreakdown(
      db,
      businessId,
      startDate,
      endDate,
    );

    final row = rows.first;
    return ProfitLossReport(
      omzetBruto: (row['omzet_bruto'] as int?) ?? 0,
      diskonNota: (discRows.first['total_disc'] as int?) ?? 0,
      totalMdr: (row['total_mdr'] as int?) ?? 0,
      totalHpp: (row['total_hpp'] as int?) ?? 0,
      bebanOperasional: (row['beban_operasional'] as int?) ?? 0,
      expenseBreakdown: breakdown,
    );
  }

  Future<CashflowReport> getCashflow(
    String businessId, {
    String? startDate,
    String? endDate,
  }) async {
    final db = await _appDb.database;
    final where = <String>['business_id = ?', 'is_void = 0'];
    final args = <Object>[businessId];
    if (startDate != null) {
      where.add('tanggal_lokal >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      where.add('tanggal_lokal <= ?');
      args.add(endDate);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN tipe = 'MASUK' THEN nominal_bersih ELSE 0 END), 0) AS op_masuk,
        COALESCE(SUM(CASE WHEN tipe = 'KELUAR' THEN nominal_bersih ELSE 0 END), 0) AS op_keluar,
        COALESCE(SUM(CASE WHEN tipe = 'MODAL' THEN nominal_bersih ELSE 0 END), 0) AS modal,
        COALESCE(SUM(CASE WHEN tipe = 'PRIVE' THEN nominal_bersih ELSE 0 END), 0) AS prive,
        COALESCE(SUM(CASE WHEN tipe = 'TRANSFER' THEN biaya_admin_mdr ELSE 0 END), 0) AS adm_tf
      FROM transactions
      WHERE ${where.join(' AND ')}
      ''',
      args,
    );

    final initRows = await db.rawQuery(
      'SELECT COALESCE(SUM(saldo_awal), 0) AS init_bal FROM wallets WHERE business_id = ?',
      <Object>[businessId],
    );
    var saldoAwal = (initRows.first['init_bal'] as int?) ?? 0;

    if (startDate != null) {
      final priorRows = await db.rawQuery(
        '''
        SELECT COALESCE(
          SUM(CASE WHEN arah = 'MASUK' THEN nominal ELSE -nominal END),
          0
        ) AS prior_net
        FROM wallet_mutations
        WHERE business_id = ? AND tanggal_lokal < ?
        ''',
        <Object>[businessId, startDate],
      );
      saldoAwal += (priorRows.first['prior_net'] as int?) ?? 0;
    }

    final mutWhere = <String>['business_id = ?'];
    final mutArgs = <Object>[businessId];
    if (startDate != null) {
      mutWhere.add('tanggal_lokal >= ?');
      mutArgs.add(startDate);
    }
    if (endDate != null) {
      mutWhere.add('tanggal_lokal <= ?');
      mutArgs.add(endDate);
    }
    final periodMutRows = await db.rawQuery(
      '''
      SELECT COALESCE(
        SUM(CASE WHEN arah = 'MASUK' THEN nominal ELSE -nominal END),
        0
      ) AS period_net
      FROM wallet_mutations
      WHERE ${mutWhere.join(' AND ')}
      ''',
      mutArgs,
    );
    final periodNet = (periodMutRows.first['period_net'] as int?) ?? 0;
    final r = rows.first;

    return CashflowReport(
      operasionalMasuk: (r['op_masuk'] as int?) ?? 0,
      operasionalKeluar: (r['op_keluar'] as int?) ?? 0,
      suntikModal: (r['modal'] as int?) ?? 0,
      privePemilik: (r['prive'] as int?) ?? 0,
      biayaAdminTransfer: (r['adm_tf'] as int?) ?? 0,
      saldoAwalPeriode: saldoAwal,
      saldoAkhirPeriode: saldoAwal + periodNet,
    );
  }

  Future<BalanceSheetReport> getBalanceSheet(String businessId) async {
    final db = await _appDb.database;

    final walletRows = await db.rawQuery(
      '''
      SELECT
        sub.tipe,
        COALESCE(SUM(sub.saldo), 0) AS total_saldo
      FROM (
        SELECT
          w.tipe,
          w.saldo_awal + COALESCE(
            SUM(CASE WHEN m.arah = 'MASUK' THEN m.nominal WHEN m.arah = 'KELUAR' THEN -m.nominal ELSE 0 END),
            0
          ) AS saldo
        FROM wallets w
        LEFT JOIN wallet_mutations m ON m.wallet_id = w.id
        WHERE w.business_id = ?
        GROUP BY w.id, w.tipe
      ) sub
      GROUP BY sub.tipe
      ''',
      <Object>[businessId],
    );

    var tunai = 0;
    var bank = 0;
    var ewallet = 0;
    for (final row in walletRows) {
      final tipe = (row['tipe'] as String?) ?? 'TUNAI';
      final saldo = (row['total_saldo'] as int?) ?? 0;
      if (tipe == 'BANK') {
        bank += saldo;
      } else if (tipe == 'EWALLET') {
        ewallet += saldo;
      } else {
        tunai += saldo;
      }
    }

    final debtRows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN jenis = 'PIUTANG' AND status != 'LUNAS'
          THEN (nominal_pokok - nominal_terbayar) ELSE 0 END), 0) AS piutang,
        COALESCE(SUM(CASE WHEN jenis = 'UTANG' AND status != 'LUNAS'
          THEN (nominal_pokok - nominal_terbayar) ELSE 0 END), 0) AS utang
      FROM debts
      WHERE business_id = ? AND is_void = 0
      ''',
      <Object>[businessId],
    );

    final stockRows = await db.rawQuery(
      '''
      SELECT COALESCE(
        SUM(CASE WHEN stok_saat_ini > 0 THEN stok_saat_ini * harga_beli_hpp ELSE 0 END),
        0
      ) AS stock_val
      FROM products
      WHERE business_id = ? AND is_active = 1
      ''',
      <Object>[businessId],
    );

    return BalanceSheetReport(
      kasTunai: tunai,
      saldoBank: bank,
      saldoEwallet: ewallet,
      totalPiutang: (debtRows.first['piutang'] as int?) ?? 0,
      nilaiStokHpp: (stockRows.first['stock_val'] as int?) ?? 0,
      totalUtang: (debtRows.first['utang'] as int?) ?? 0,
    );
  }

  Future<UmkmTaxReport> getUmkmTax(
    String businessId, {
    required int year,
    required double tarifPajakPersen,
  }) async {
    final db = await _appDb.database;
    final startYmd = '${year.toString().padLeft(4, '0')}-01-01';
    final endYmd = '${year.toString().padLeft(4, '0')}-12-31';
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(nominal_bruto), 0) AS omzet_tahunan
      FROM transactions
      WHERE business_id = ? AND is_void = 0 AND tipe = 'MASUK'
        AND tanggal_lokal >= ? AND tanggal_lokal <= ?
      ''',
      <Object>[businessId, startYmd, endYmd],
    );

    return UmkmTaxReport(
      tahunBuku: year,
      omzetBrutoTahunan: (rows.first['omzet_tahunan'] as int?) ?? 0,
      tarifPajakPersen: tarifPajakPersen,
    );
  }

  Future<FullReportSnapshot> getFullSnapshot(
    Business business, {
    String? startDate,
    String? endDate,
    required bool monthlyBucket,
    bool isDaily = false,
    String? selectedDayYmd,
  }) async {
    final db = await _appDb.database;
    final year = startDate != null && startDate.length >= 4
        ? (int.tryParse(startDate.substring(0, 4)) ?? DateTime.now().year)
        : DateTime.now().year;

    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      getProfitLoss(business.id, startDate: startDate, endDate: endDate),
      getCashflow(business.id, startDate: startDate, endDate: endDate),
      getBalanceSheet(business.id),
      getUmkmTax(
        business.id,
        year: year,
        tarifPajakPersen: business.tarifPajakPersen,
      ),
      ReportQueries.getTrendSeries(
        db,
        business.id,
        startDate,
        endDate,
        monthlyBucket: monthlyBucket,
      ),
      ReportQueries.getInsights(
        db,
        business,
        startDate,
        endDate,
        isDaily: isDaily,
        selectedDayYmd: selectedDayYmd,
      ),
    ]);

    return FullReportSnapshot(
      profitLoss: results[0] as ProfitLossReport,
      cashflow: results[1] as CashflowReport,
      balanceSheet: results[2] as BalanceSheetReport,
      taxReport: results[3] as UmkmTaxReport,
      trendSeries: results[4] as List<TrendPoint>,
      insights: results[5] as ReportInsights,
    );
  }

  Future<ConsolidatedReport> getConsolidatedReport({
    String? startDate,
    String? endDate,
  }) async {
    final db = await _appDb.database;
    final txFilter = <String>['t.is_void = 0'];
    final args = <Object>[];
    if (startDate != null) {
      txFilter.add('t.tanggal_lokal >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      txFilter.add('t.tanggal_lokal <= ?');
      args.add(endDate);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        b.id,
        b.nama,
        b.jenis_usaha,
        COALESCE(w_agg.total_kas, 0) AS total_kas,
        COALESCE(t_agg.omzet_bersih, 0) AS omzet_bersih,
        COALESCE(t_agg.total_beban, 0) AS total_beban
      FROM businesses b
      LEFT JOIN (
        SELECT
          w.business_id,
          SUM(w.saldo_awal) + COALESCE((
            SELECT SUM(CASE WHEN m.arah = 'MASUK' THEN m.nominal ELSE -m.nominal END)
            FROM wallet_mutations m
            WHERE m.business_id = w.business_id
          ), 0) AS total_kas
        FROM wallets w
        GROUP BY w.business_id
      ) w_agg ON w_agg.business_id = b.id
      LEFT JOIN (
        SELECT
          t.business_id,
          SUM(CASE WHEN t.tipe = 'MASUK' THEN t.nominal_bersih ELSE 0 END) AS omzet_bersih,
          SUM(CASE WHEN t.tipe = 'KELUAR' THEN t.nominal_bersih ELSE 0 END) +
            SUM(CASE WHEN t.tipe = 'MASUK' THEN t.total_hpp ELSE 0 END) AS total_beban
        FROM transactions t
        WHERE ${txFilter.join(' AND ')}
        GROUP BY t.business_id
      ) t_agg ON t_agg.business_id = b.id
      WHERE b.is_active = 1
      ORDER BY b.created_at ASC
      ''',
      args,
    );

    final items = rows.map((r) {
      final omzet = (r['omzet_bersih'] as int?) ?? 0;
      final beban = (r['total_beban'] as int?) ?? 0;
      return BusinessConsolidatedItem(
        businessId: r['id'] as String,
        nama: (r['nama'] as String?) ?? '',
        jenisUsaha: (r['jenis_usaha'] as String?) ?? 'WARUNG_TOKO',
        totalKas: (r['total_kas'] as int?) ?? 0,
        omzetBersih: omzet,
        totalBeban: beban,
        labaBersih: omzet - beban,
      );
    }).toList();

    return ConsolidatedReport(items: items);
  }

  Future<List<TrendPoint>> getKurMonthlyStability(
    String businessId, {
    required int months,
    DateTime? now,
  }) async {
    final db = await _appDb.database;
    return ReportQueries.getMonthlyStabilitySeries(
      db,
      businessId,
      months: months,
      now: now,
    );
  }

  Future<Map<String, dynamic>> buildExportPayload({
    required Business business,
    required String periodLabel,
    String? startDate,
    String? endDate,
    int? kurMonths,
  }) async {
    final pl = await getProfitLoss(
      business.id,
      startDate: startDate,
      endDate: endDate,
    );
    final cf = await getCashflow(
      business.id,
      startDate: startDate,
      endDate: endDate,
    );
    final bs = await getBalanceSheet(business.id);
    final stability = kurMonths != null
        ? await getKurMonthlyStability(business.id, months: kurMonths)
        : const <TrendPoint>[];

    return ReportExportQueries.buildPayload(
      _appDb,
      business: business,
      periodLabel: periodLabel,
      profitLoss: pl,
      cashflow: cf,
      balanceSheet: bs,
      monthlyStability: stability,
      startDate: startDate,
      endDate: endDate,
    );
  }
}
