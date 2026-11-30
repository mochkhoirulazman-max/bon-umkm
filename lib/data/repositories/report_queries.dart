import 'package:sqflite/sqflite.dart';

import '../../core/utils/date_helper.dart';
import '../models/business.dart';
import '../models/report_models.dart';

class ReportQueries {
  const ReportQueries();

  static Future<List<CategoryBreakdownItem>> getExpenseBreakdown(
    Database db,
    String businessId,
    String? startDate,
    String? endDate,
  ) async {
    final where = <String>[
      't.business_id = ?',
      't.is_void = 0',
      "t.tipe = 'KELUAR'",
    ];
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
        t.category_id,
        COALESCE(c.nama, 'Pengeluaran Lainnya') AS cat_name,
        COALESCE(c.color_hex, '#F43F5E') AS color_hex,
        COALESCE(c.kelompok_akuntansi, 'OPERASIONAL') AS kelompok,
        COALESCE(SUM(t.nominal_bersih), 0) AS total
      FROM transactions t
      LEFT JOIN categories c ON c.id = t.category_id
      WHERE ${where.join(' AND ')}
      GROUP BY t.category_id, cat_name, color_hex, kelompok
      ORDER BY total DESC
      ''',
      args,
    );

    return rows
        .map(
          (r) => CategoryBreakdownItem(
            categoryId: r['category_id'] as String?,
            nama: (r['cat_name'] as String?) ?? 'Pengeluaran Lainnya',
            colorHex: (r['color_hex'] as String?) ?? '#F43F5E',
            kelompok: (r['kelompok'] as String?) ?? 'OPERASIONAL',
            total: (r['total'] as int?) ?? 0,
          ),
        )
        .where((e) => e.total > 0)
        .toList();
  }

  static Future<List<TrendPoint>> getTrendSeries(
    Database db,
    String businessId,
    String? startDate,
    String? endDate, {
    required bool monthlyBucket,
  }) async {
    final bucketExpr = monthlyBucket
        ? 'substr(t.tanggal_lokal, 1, 7)'
        : 't.tanggal_lokal';
    final where = <String>[
      't.business_id = ?',
      't.is_void = 0',
      "t.tipe IN ('MASUK', 'KELUAR')",
    ];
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
        $bucketExpr AS bucket,
        COALESCE(SUM(CASE WHEN t.tipe = 'MASUK' THEN t.nominal_bersih ELSE 0 END), 0) AS masuk,
        COALESCE(SUM(CASE WHEN t.tipe = 'KELUAR' THEN t.nominal_bersih ELSE 0 END), 0) AS keluar
      FROM transactions t
      WHERE ${where.join(' AND ')}
      GROUP BY bucket
      ORDER BY bucket ASC
      LIMIT 31
      ''',
      args,
    );

    return rows.map((r) {
      final raw = (r['bucket'] as String?) ?? '';
      final label = monthlyBucket
          ? (raw.length >= 7 ? raw.substring(5, 7) : raw)
          : (raw.length >= 10 ? raw.substring(8, 10) : raw);
      return TrendPoint(
        label: label,
        masuk: (r['masuk'] as int?) ?? 0,
        keluar: (r['keluar'] as int?) ?? 0,
      );
    }).toList();
  }

  static Future<List<TrendPoint>> getMonthlyStabilitySeries(
    Database db,
    String businessId, {
    required int months,
    DateTime? now,
  }) async {
    final ref = now ?? DateTime.now();
    final startMonth = DateTime(ref.year, ref.month - (months - 1), 1);
    final endMonth = DateTime(ref.year, ref.month + 1, 0);
    final startYmd = DateHelper.toLocalDateKey(startMonth);
    final endYmd = DateHelper.toLocalDateKey(endMonth);

    final rows = await db.rawQuery(
      '''
      SELECT
        substr(t.tanggal_lokal, 1, 7) AS ym,
        COALESCE(SUM(CASE WHEN t.tipe = 'MASUK' THEN t.nominal_bersih ELSE 0 END), 0) AS masuk,
        COALESCE(SUM(CASE WHEN t.tipe = 'KELUAR' THEN t.nominal_bersih ELSE 0 END), 0) AS keluar
      FROM transactions t
      WHERE t.business_id = ?
        AND t.is_void = 0
        AND t.tanggal_lokal >= ?
        AND t.tanggal_lokal <= ?
        AND t.tipe IN ('MASUK', 'KELUAR')
      GROUP BY ym
      ORDER BY ym ASC
      ''',
      <Object>[businessId, startYmd, endYmd],
    );

    final byYm = <String, ({int masuk, int keluar})>{};
    for (final r in rows) {
      byYm[(r['ym'] as String?) ?? ''] = (
        masuk: (r['masuk'] as int?) ?? 0,
        keluar: (r['keluar'] as int?) ?? 0,
      );
    }

    final result = <TrendPoint>[];
    for (var i = 0; i < months; i++) {
      final m = DateTime(startMonth.year, startMonth.month + i, 1);
      final ym = '${m.year.toString().padLeft(4, '0')}-'
          '${m.month.toString().padLeft(2, '0')}';
      final data = byYm[ym];
      result.add(
        TrendPoint(
          label: ym,
          masuk: data?.masuk ?? 0,
          keluar: data?.keluar ?? 0,
        ),
      );
    }
    return result;
  }

  static Future<ReportInsights> getInsights(
    Database db,
    Business business,
    String? startDate,
    String? endDate, {
    required bool isDaily,
    String? selectedDayYmd,
  }) async {
    final where = <String>[
      't.business_id = ?',
      't.is_void = 0',
      "t.tipe = 'MASUK'",
    ];
    final args = <Object>[business.id];
    if (startDate != null) {
      where.add('t.tanggal_lokal >= ?');
      args.add(startDate);
    }
    if (endDate != null) {
      where.add('t.tanggal_lokal <= ?');
      args.add(endDate);
    }

    final dayRows = await db.rawQuery(
      '''
      SELECT
        t.tanggal_lokal AS tgl,
        COALESCE(SUM(t.nominal_bersih), 0) AS total
      FROM transactions t
      WHERE ${where.join(' AND ')}
      GROUP BY t.tanggal_lokal
      ORDER BY total DESC
      ''',
      args,
    );

    var bestDayLabel = '-';
    var bestDayOmzet = 0;
    var avgDaily = 0;
    if (dayRows.isNotEmpty) {
      bestDayLabel = DateHelper.formatShortDate(
        (dayRows.first['tgl'] as String?) ?? '',
      );
      bestDayOmzet = (dayRows.first['total'] as int?) ?? 0;
      final sum = dayRows.fold<int>(
        0,
        (s, r) => s + ((r['total'] as int?) ?? 0),
      );
      avgDaily = (sum / dayRows.length).round();
    }

    double? vsYesterdayPct;
    if (isDaily && selectedDayYmd != null) {
      final dt = DateHelper.parseLocalDate(selectedDayYmd);
      final prevYmd = DateHelper.toLocalDateKey(
        dt.subtract(const Duration(days: 1)),
      );
      final compRows = await db.rawQuery(
        '''
        SELECT
          COALESCE(SUM(CASE WHEN tanggal_lokal = ? THEN nominal_bersih ELSE 0 END), 0) AS cur_val,
          COALESCE(SUM(CASE WHEN tanggal_lokal = ? THEN nominal_bersih ELSE 0 END), 0) AS prev_val
        FROM transactions
        WHERE business_id = ? AND is_void = 0 AND tipe = 'MASUK'
          AND tanggal_lokal IN (?, ?)
        ''',
        <Object>[selectedDayYmd, prevYmd, business.id, selectedDayYmd, prevYmd],
      );
      final cur = (compRows.first['cur_val'] as int?) ?? 0;
      final prev = (compRows.first['prev_val'] as int?) ?? 0;
      if (prev > 0) {
        vsYesterdayPct = ((cur - prev) / prev) * 100;
      } else if (cur > 0) {
        vsYesterdayPct = 100.0;
      } else {
        vsYesterdayPct = 0.0;
      }
    }

    // Top 5 products from non-void receipts in range
    final recWhere = <String>['r.business_id = ?', 'r.is_void = 0'];
    final recArgs = <Object>[business.id];
    if (startDate != null) {
      recWhere.add('substr(r.created_at, 1, 10) >= ?');
      recArgs.add(startDate);
    }
    if (endDate != null) {
      recWhere.add('substr(r.created_at, 1, 10) <= ?');
      recArgs.add(endDate);
    }
    final prodRows = await db.rawQuery(
      '''
      SELECT
        ri.nama_item,
        COALESCE(SUM(ri.qty), 0) AS total_qty,
        COALESCE(SUM((ri.qty * ri.harga_satuan) - ri.diskon_item), 0) AS total_omzet,
        COALESCE(SUM(((ri.qty * ri.harga_satuan) - ri.diskon_item) - (ri.qty * ri.hpp_satuan)), 0) AS total_profit
      FROM receipt_items ri
      INNER JOIN receipts r ON r.id = ri.receipt_id
      WHERE ${recWhere.join(' AND ')}
      GROUP BY ri.nama_item
      ORDER BY total_qty DESC, total_omzet DESC
      LIMIT 5
      ''',
      recArgs,
    );
    final topProducts = prodRows
        .map(
          (r) => TopProductStat(
            namaItem: (r['nama_item'] as String?) ?? '-',
            totalQty: (r['total_qty'] as int?) ?? 0,
            totalOmzet: (r['total_omzet'] as int?) ?? 0,
            totalProfit: (r['total_profit'] as int?) ?? 0,
          ),
        )
        .toList();

    // Current calendar month omzet for Target Omzet Bulanan progress bar
    final now = DateTime.now();
    final monthStart = DateHelper.toLocalDateKey(
      DateTime(now.year, now.month, 1),
    );
    final monthEnd = DateHelper.toLocalDateKey(
      DateTime(now.year, now.month + 1, 0),
    );
    final monthRes = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(nominal_bersih), 0) AS omzet_bulan
      FROM transactions
      WHERE business_id = ? AND is_void = 0 AND tipe = 'MASUK'
        AND tanggal_lokal >= ? AND tanggal_lokal <= ?
      ''',
      <Object>[business.id, monthStart, monthEnd],
    );
    final omzetBulan = (monthRes.first['omzet_bulan'] as int?) ?? 0;

    return ReportInsights(
      hariTeramaiLabel: bestDayLabel,
      hariTeramaiOmzet: bestDayOmzet,
      rataRataOmzetHarian: avgDaily,
      vsYesterdayPercent: vsYesterdayPct,
      topProducts: topProducts,
      omzetBulanIni: omzetBulan,
      targetOmzetBulanan: business.targetOmzetBulanan,
    );
  }
}
