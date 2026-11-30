enum ReportPeriodMode {
  harian('Harian'),
  mingguan('Mingguan'),
  bulanan('Bulanan'),
  tahunan('Tahunan'),
  semuaWaktu('Semua'),
  kustom('Kustom');

  const ReportPeriodMode(this.label);

  final String label;
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    this.categoryId,
    required this.nama,
    required this.colorHex,
    required this.kelompok,
    required this.total,
  });

  final String? categoryId;
  final String nama;
  final String colorHex;
  final String kelompok;
  final int total;
}

class ProfitLossReport {
  const ProfitLossReport({
    this.omzetBruto = 0,
    this.diskonNota = 0,
    this.totalMdr = 0,
    this.totalHpp = 0,
    this.bebanOperasional = 0,
    this.expenseBreakdown = const <CategoryBreakdownItem>[],
  });

  final int omzetBruto;
  final int diskonNota;
  final int totalMdr;
  final int totalHpp;
  final int bebanOperasional;
  final List<CategoryBreakdownItem> expenseBreakdown;

  int get omzetBersih => omzetBruto - totalMdr;
  int get labaKotor => omzetBersih - totalHpp;
  int get labaBersih => labaKotor - bebanOperasional;
  int get totalBeban => totalHpp + bebanOperasional;
}

class CashflowReport {
  const CashflowReport({
    this.operasionalMasuk = 0,
    this.operasionalKeluar = 0,
    this.suntikModal = 0,
    this.privePemilik = 0,
    this.biayaAdminTransfer = 0,
    this.saldoAwalPeriode = 0,
    this.saldoAkhirPeriode = 0,
  });

  final int operasionalMasuk;
  final int operasionalKeluar;
  final int suntikModal;
  final int privePemilik;
  final int biayaAdminTransfer;
  final int saldoAwalPeriode;
  final int saldoAkhirPeriode;

  int get arusKasOperasional => operasionalMasuk - operasionalKeluar;
  int get arusKasPendanaan => suntikModal - privePemilik;
  int get perubahanKasBersih =>
      arusKasOperasional + arusKasPendanaan - biayaAdminTransfer;
}

class BalanceSheetReport {
  const BalanceSheetReport({
    this.kasTunai = 0,
    this.saldoBank = 0,
    this.saldoEwallet = 0,
    this.totalPiutang = 0,
    this.nilaiStokHpp = 0,
    this.totalUtang = 0,
  });

  final int kasTunai;
  final int saldoBank;
  final int saldoEwallet;
  final int totalPiutang;
  final int nilaiStokHpp;
  final int totalUtang;

  int get totalKas => kasTunai + saldoBank + saldoEwallet;
  int get totalAset => totalKas + totalPiutang + nilaiStokHpp;
  int get totalKewajiban => totalUtang;
  int get kekayaanBersih => totalAset - totalKewajiban;
}

class UmkmTaxReport {
  const UmkmTaxReport({
    required this.tahunBuku,
    this.omzetBrutoTahunan = 0,
    this.tarifPajakPersen = 0.5,
  });

  static const int batasBebasPajak = 500000000;

  final int tahunBuku;
  final int omzetBrutoTahunan;
  final double tarifPajakPersen;

  int get omzetKenaPajak =>
      omzetBrutoTahunan > batasBebasPajak
          ? omzetBrutoTahunan - batasBebasPajak
          : 0;

  int get estimasiPajak =>
      (omzetKenaPajak * (tarifPajakPersen / 100)).round();

  double get progressRatio =>
      (omzetBrutoTahunan / batasBebasPajak).clamp(0.0, 1.0);
}

class TrendPoint {
  const TrendPoint({
    required this.label,
    required this.masuk,
    required this.keluar,
  });

  final String label;
  final int masuk;
  final int keluar;

  int get laba => masuk - keluar;
}

class TopProductStat {
  const TopProductStat({
    required this.namaItem,
    required this.totalQty,
    required this.totalOmzet,
    required this.totalProfit,
  });

  final String namaItem;
  final int totalQty;
  final int totalOmzet;
  final int totalProfit;
}

class ReportInsights {
  const ReportInsights({
    this.hariTeramaiLabel = '-',
    this.hariTeramaiOmzet = 0,
    this.rataRataOmzetHarian = 0,
    this.vsYesterdayPercent,
    this.topProducts = const <TopProductStat>[],
    this.omzetBulanIni = 0,
    this.targetOmzetBulanan = 0,
  });

  final String hariTeramaiLabel;
  final int hariTeramaiOmzet;
  final int rataRataOmzetHarian;
  final double? vsYesterdayPercent;
  final List<TopProductStat> topProducts;
  final int omzetBulanIni;
  final int targetOmzetBulanan;

  double get targetProgress {
    if (targetOmzetBulanan <= 0) return 0;
    return (omzetBulanIni / targetOmzetBulanan).clamp(0.0, 1.0);
  }
}

class FullReportSnapshot {
  const FullReportSnapshot({
    required this.profitLoss,
    required this.cashflow,
    required this.balanceSheet,
    required this.taxReport,
    required this.trendSeries,
    required this.insights,
  });

  final ProfitLossReport profitLoss;
  final CashflowReport cashflow;
  final BalanceSheetReport balanceSheet;
  final UmkmTaxReport taxReport;
  final List<TrendPoint> trendSeries;
  final ReportInsights insights;
}

class BusinessConsolidatedItem {
  const BusinessConsolidatedItem({
    required this.businessId,
    required this.nama,
    required this.jenisUsaha,
    required this.totalKas,
    required this.omzetBersih,
    required this.totalBeban,
    required this.labaBersih,
  });

  final String businessId;
  final String nama;
  final String jenisUsaha;
  final int totalKas;
  final int omzetBersih;
  final int totalBeban;
  final int labaBersih;
}

class ConsolidatedReport {
  const ConsolidatedReport({
    this.items = const <BusinessConsolidatedItem>[],
  });

  final List<BusinessConsolidatedItem> items;

  int get totalKasSemua => items.fold<int>(0, (s, e) => s + e.totalKas);
  int get totalOmzetSemua => items.fold<int>(0, (s, e) => s + e.omzetBersih);
  int get totalBebanSemua => items.fold<int>(0, (s, e) => s + e.totalBeban);
  int get totalLabaSemua => items.fold<int>(0, (s, e) => s + e.labaBersih);
}
