import '../../core/utils/date_helper.dart';
import '../database/app_database.dart';
import '../models/business.dart';
import '../models/report_models.dart';

class ReportExportQueries {
  const ReportExportQueries();

  static Future<Map<String, dynamic>> buildPayload(
    AppDatabase appDb, {
    required Business business,
    required String periodLabel,
    required ProfitLossReport profitLoss,
    required CashflowReport cashflow,
    required BalanceSheetReport balanceSheet,
    required List<TrendPoint> monthlyStability,
    String? startDate,
    String? endDate,
  }) async {
    final db = await appDb.database;

    final txWhere = <String>['t.business_id = ?', 't.is_void = 0'];
    final txArgs = <Object>[business.id];
    if (startDate != null) {
      txWhere.add('t.tanggal_lokal >= ?');
      txArgs.add(startDate);
    }
    if (endDate != null) {
      txWhere.add('t.tanggal_lokal <= ?');
      txArgs.add(endDate);
    }

    final txRows = await db.rawQuery(
      '''
      SELECT
        t.tanggal_lokal,
        t.tipe,
        COALESCE(c.nama, t.tipe) AS kategori,
        COALESCE(w.nama, 'Dompet') AS dompet,
        t.nominal_bruto,
        t.biaya_admin_mdr,
        t.nominal_bersih,
        t.catatan,
        t.operator_nama
      FROM transactions t
      LEFT JOIN categories c ON c.id = t.category_id
      LEFT JOIN wallets w ON w.id = t.wallet_id
      WHERE ${txWhere.join(' AND ')}
      ORDER BY t.tanggal_lokal DESC, t.waktu_transaksi DESC
      ''',
      txArgs,
    );

    final debtRows = await db.rawQuery(
      '''
      SELECT
        c.nama AS kontak,
        d.jenis,
        d.nominal_pokok,
        d.nominal_terbayar,
        (d.nominal_pokok - d.nominal_terbayar) AS sisa,
        d.tanggal_mulai,
        COALESCE(d.tanggal_jatuh_tempo, '-') AS jatuh_tempo,
        d.status
      FROM debts d
      INNER JOIN contacts c ON c.id = d.contact_id
      WHERE d.business_id = ? AND d.is_void = 0
      ORDER BY d.status ASC, d.tanggal_mulai DESC
      ''',
      <Object>[business.id],
    );

    final prodRows = await db.query(
      'products',
      where: 'business_id = ? AND is_active = 1',
      whereArgs: <Object>[business.id],
      orderBy: 'nama ASC',
    );

    return <String, dynamic>{
      'businessName': business.nama,
      'businessAddress': business.alamat,
      'businessWa': business.noWa,
      'periodLabel': periodLabel,
      'generatedDate': DateHelper.toLocalDateKey(DateTime.now()),
      'profitLoss': <String, dynamic>{
        'omzetBruto': profitLoss.omzetBruto,
        'diskonNota': profitLoss.diskonNota,
        'totalMdr': profitLoss.totalMdr,
        'omzetBersih': profitLoss.omzetBersih,
        'totalHpp': profitLoss.totalHpp,
        'labaKotor': profitLoss.labaKotor,
        'bebanOperasional': profitLoss.bebanOperasional,
        'labaBersih': profitLoss.labaBersih,
        'breakdown': profitLoss.expenseBreakdown
            .map(
              (b) => <String, dynamic>{
                'nama': b.nama,
                'kelompok': b.kelompok,
                'total': b.total,
              },
            )
            .toList(),
      },
      'cashflow': <String, dynamic>{
        'operasionalMasuk': cashflow.operasionalMasuk,
        'operasionalKeluar': cashflow.operasionalKeluar,
        'arusKasOperasional': cashflow.arusKasOperasional,
        'suntikModal': cashflow.suntikModal,
        'privePemilik': cashflow.privePemilik,
        'arusKasPendanaan': cashflow.arusKasPendanaan,
        'biayaAdminTransfer': cashflow.biayaAdminTransfer,
        'saldoAwalPeriode': cashflow.saldoAwalPeriode,
        'saldoAkhirPeriode': cashflow.saldoAkhirPeriode,
      },
      'balanceSheet': <String, dynamic>{
        'kasTunai': balanceSheet.kasTunai,
        'saldoBank': balanceSheet.saldoBank,
        'saldoEwallet': balanceSheet.saldoEwallet,
        'totalKas': balanceSheet.totalKas,
        'totalPiutang': balanceSheet.totalPiutang,
        'nilaiStokHpp': balanceSheet.nilaiStokHpp,
        'totalAset': balanceSheet.totalAset,
        'totalUtang': balanceSheet.totalUtang,
        'kekayaanBersih': balanceSheet.kekayaanBersih,
      },
      'transactions': txRows
          .map((r) => Map<String, dynamic>.from(r))
          .toList(),
      'debts': debtRows.map((r) => Map<String, dynamic>.from(r)).toList(),
      'products': prodRows.map((r) => Map<String, dynamic>.from(r)).toList(),
      'monthlyStability': monthlyStability
          .map(
            (m) => <String, dynamic>{
              'label': m.label,
              'masuk': m.masuk,
              'keluar': m.keluar,
              'laba': m.laba,
            },
          )
          .toList(),
    };
  }
}
