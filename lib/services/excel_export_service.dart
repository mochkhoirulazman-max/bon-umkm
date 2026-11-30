import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'whatsapp_service.dart';

class ExcelExportService {
  ExcelExportService._();

  static Future<Uint8List> generateBytes(Map<String, dynamic> payload) {
    return compute(buildExcelReportBytes, payload);
  }

  static Future<void> saveAndShareExcel({
    required Uint8List bytes,
    required String fileName,
    required String shareText,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final safe = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final filePath = p.join(tempDir.path, safe);
    await File(filePath).writeAsBytes(bytes, flush: true);
    await WhatsAppService.shareFile(filePath: filePath, text: shareText);
  }
}

Future<Uint8List> buildExcelReportBytes(Map<String, dynamic> payload) async {
  final excel = Excel.createExcel();
  excel.rename('Sheet1', 'Ringkasan');

  final bizName = (payload['businessName'] as String?) ?? 'Usaha Saya';
  final period = (payload['periodLabel'] as String?) ?? '-';
  final pl = (payload['profitLoss'] as Map<String, dynamic>?) ??
      const <String, dynamic>{};
  final cf = (payload['cashflow'] as Map<String, dynamic>?) ??
      const <String, dynamic>{};
  final bs = (payload['balanceSheet'] as Map<String, dynamic>?) ??
      const <String, dynamic>{};
  final txs = (payload['transactions'] as List<dynamic>?) ?? const <dynamic>[];
  final debts = (payload['debts'] as List<dynamic>?) ?? const <dynamic>[];
  final prods = (payload['products'] as List<dynamic>?) ?? const <dynamic>[];

  _buildSummarySheet(excel['Ringkasan'], bizName, period, pl, cf, bs);
  _buildTransactionsSheet(excel['Transaksi'], bizName, period, txs);
  _buildProfitLossSheet(excel['Laba Rugi'], bizName, period, pl);
  _buildDebtsSheet(excel['Kasbon'], bizName, period, debts);
  _buildProductsSheet(excel['Produk & Stok'], bizName, period, prods);

  final encoded = excel.encode();
  return Uint8List.fromList(encoded ?? <int>[]);
}

final CellStyle _titleStyle = CellStyle(
  bold: true,
  fontSize: 13,
  fontColorHex: ExcelColor.fromHexString('#059669'),
  horizontalAlign: HorizontalAlign.Left,
  verticalAlign: VerticalAlign.Center,
);

final CellStyle _headerStyle = CellStyle(
  bold: true,
  fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
  backgroundColorHex: ExcelColor.fromHexString('#059669'),
  horizontalAlign: HorizontalAlign.Center,
  verticalAlign: VerticalAlign.Center,
);

final CellStyle _moneyStyle = CellStyle(
  horizontalAlign: HorizontalAlign.Right,
  numberFormat: NumFormat.standard_3,
);

final CellStyle _grandTotalLabelStyle = CellStyle(
  bold: true,
  backgroundColorHex: ExcelColor.fromHexString('#D1FAE5'),
  horizontalAlign: HorizontalAlign.Left,
);

final CellStyle _grandTotalMoneyStyle = CellStyle(
  bold: true,
  backgroundColorHex: ExcelColor.fromHexString('#D1FAE5'),
  horizontalAlign: HorizontalAlign.Right,
  numberFormat: NumFormat.standard_3,
);

CellStyle _softFillStyle(String hex, {bool isMoney = false}) {
  return isMoney
      ? CellStyle(
          backgroundColorHex: ExcelColor.fromHexString(hex),
          horizontalAlign: HorizontalAlign.Right,
          numberFormat: NumFormat.standard_3,
        )
      : CellStyle(
          backgroundColorHex: ExcelColor.fromHexString(hex),
          horizontalAlign: HorizontalAlign.Left,
        );
}

void _writeBanner(Sheet sheet, String title, String subtitle, int colCount) {
  sheet.merge(
    CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
    CellIndex.indexByColumnRow(columnIndex: colCount - 1, rowIndex: 0),
  );
  final tCell = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0));
  tCell.value = TextCellValue(title);
  tCell.cellStyle = _titleStyle;

  sheet.merge(
    CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1),
    CellIndex.indexByColumnRow(columnIndex: colCount - 1, rowIndex: 1),
  );
  sheet
      .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 1))
      .value = TextCellValue(subtitle);
}

void _writeHeaderRow(Sheet sheet, int rowIdx, List<String> headers) {
  for (var c = 0; c < headers.length; c++) {
    final cell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: c, rowIndex: rowIdx),
    );
    cell.value = TextCellValue(headers[c]);
    cell.cellStyle = _headerStyle;
  }
}

void _buildSummarySheet(
  Sheet sheet,
  String bizName,
  String period,
  Map<String, dynamic> pl,
  Map<String, dynamic> cf,
  Map<String, dynamic> bs,
) {
  sheet.setColumnWidth(0, 34);
  sheet.setColumnWidth(1, 22);
  _writeBanner(sheet, '$bizName — RINGKASAN KEUANGAN', 'Periode: $period', 2);
  _writeHeaderRow(sheet, 3, <String>['Pos Keuangan', 'Nominal (Rp)']);

  final rows = <(String, int)>[
    ('Omzet Bruto', _asInt(pl['omzetBruto'])),
    ('Omzet Bersih (Setelah MDR)', _asInt(pl['omzetBersih'])),
    ('Total HPP / Modal Pokok', _asInt(pl['totalHpp'])),
    ('Beban Operasional', _asInt(pl['bebanOperasional'])),
    ('Laba Bersih Usaha', _asInt(pl['labaBersih'])),
    ('Arus Kas Operasional', _asInt(cf['arusKasOperasional'])),
    ('Saldo Akhir Seluruh Dompet', _asInt(cf['saldoAkhirPeriode'])),
    ('Piutang Pelanggan Aktif', _asInt(bs['totalPiutang'])),
    ('Utang Supplier Aktif', _asInt(bs['totalUtang'])),
    ('Nilai Stok Produk (HPP)', _asInt(bs['nilaiStokHpp'])),
  ];

  var r = 4;
  for (final item in rows) {
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r))
        .value = TextCellValue(item.$1);
    final valCell = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r),
    );
    valCell.value = IntCellValue(item.$2);
    valCell.cellStyle = _moneyStyle;
    r++;
  }

  final gtLabel = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r),
  );
  gtLabel.value = TextCellValue('GRAND TOTAL KEKAYAAN BERSIH');
  gtLabel.cellStyle = _grandTotalLabelStyle;
  final gtVal = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r),
  );
  gtVal.value = IntCellValue(_asInt(bs['kekayaanBersih']));
  gtVal.cellStyle = _grandTotalMoneyStyle;
}

void _buildTransactionsSheet(
  Sheet sheet,
  String bizName,
  String period,
  List<dynamic> txs,
) {
  sheet.setColumnWidth(0, 14);
  sheet.setColumnWidth(1, 12);
  sheet.setColumnWidth(2, 24);
  sheet.setColumnWidth(3, 18);
  sheet.setColumnWidth(4, 18);
  sheet.setColumnWidth(5, 16);
  sheet.setColumnWidth(6, 26);
  sheet.setColumnWidth(7, 16);

  _writeBanner(sheet, '$bizName — BUKU TRANSAKSI', 'Periode: $period', 8);
  _writeHeaderRow(sheet, 3, <String>[
    'Tanggal',
    'Tipe',
    'Kategori',
    'Dompet',
    'Nominal Bersih',
    'Biaya MDR',
    'Catatan',
    'Operator',
  ]);

  var r = 4;
  var totalNet = 0;
  var totalMdr = 0;
  for (final raw in txs) {
    final m = raw as Map<String, dynamic>;
    final tipe = (m['tipe'] as String?) ?? '';
    final net = _asInt(m['nominal_bersih']);
    final mdr = _asInt(m['biaya_admin_mdr']);
    totalNet += tipe == 'KELUAR' || tipe == 'PRIVE' ? -net : net;
    totalMdr += mdr;

    final fillHex = tipe == 'MASUK' || tipe == 'MODAL'
        ? '#ECFDF5'
        : (tipe == 'KELUAR' || tipe == 'PRIVE' ? '#FFF1F2' : '#EFF6FF');

    final vals = <CellValue>[
      TextCellValue((m['tanggal_lokal'] as String?) ?? ''),
      TextCellValue(tipe),
      TextCellValue((m['kategori'] as String?) ?? ''),
      TextCellValue((m['dompet'] as String?) ?? ''),
      IntCellValue(net),
      IntCellValue(mdr),
      TextCellValue((m['catatan'] as String?) ?? ''),
      TextCellValue((m['operator_nama'] as String?) ?? 'Pemilik'),
    ];
    for (var c = 0; c < vals.length; c++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r),
      );
      cell.value = vals[c];
      cell.cellStyle = _softFillStyle(fillHex, isMoney: c == 4 || c == 5);
    }
    r++;
  }

  final gt0 = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r));
  gt0.value = TextCellValue('GRAND TOTAL');
  gt0.cellStyle = _grandTotalLabelStyle;
  final gtNet = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: r),
  );
  gtNet.value = IntCellValue(totalNet);
  gtNet.cellStyle = _grandTotalMoneyStyle;
  final gtMdr = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: r),
  );
  gtMdr.value = IntCellValue(totalMdr);
  gtMdr.cellStyle = _grandTotalMoneyStyle;
}

void _buildProfitLossSheet(
  Sheet sheet,
  String bizName,
  String period,
  Map<String, dynamic> pl,
) {
  sheet.setColumnWidth(0, 34);
  sheet.setColumnWidth(1, 22);
  _writeBanner(sheet, '$bizName — LABA RUGI', 'Periode: $period', 2);
  _writeHeaderRow(sheet, 3, <String>['Komponen Laba Rugi', 'Jumlah (Rp)']);

  final breakdown = (pl['breakdown'] as List<dynamic>?) ?? const <dynamic>[];
  final lines = <(String, int)>[
    ('Omzet Bruto', _asInt(pl['omzetBruto'])),
    ('Potongan MDR / Biaya Layanan', -_asInt(pl['totalMdr'])),
    ('Omzet Bersih', _asInt(pl['omzetBersih'])),
    ('HPP / Modal Pokok', -_asInt(pl['totalHpp'])),
    ('Laba Kotor', _asInt(pl['labaKotor'])),
    ('Total Beban Operasional', -_asInt(pl['bebanOperasional'])),
    for (final b in breakdown)
      (
        '  • ${(b as Map<String, dynamic>)['nama']}',
        -_asInt(b['total']),
      ),
  ];

  var r = 4;
  for (final item in lines) {
    sheet
        .cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r))
        .value = TextCellValue(item.$1);
    final vc = sheet.cell(
      CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r),
    );
    vc.value = IntCellValue(item.$2);
    vc.cellStyle = _moneyStyle;
    r++;
  }

  final gt0 = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r));
  gt0.value = TextCellValue('GRAND TOTAL LABA BERSIH');
  gt0.cellStyle = _grandTotalLabelStyle;
  final gt1 = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: r));
  gt1.value = IntCellValue(_asInt(pl['labaBersih']));
  gt1.cellStyle = _grandTotalMoneyStyle;
}

void _buildDebtsSheet(
  Sheet sheet,
  String bizName,
  String period,
  List<dynamic> debts,
) {
  sheet.setColumnWidth(0, 24);
  sheet.setColumnWidth(1, 14);
  sheet.setColumnWidth(2, 18);
  sheet.setColumnWidth(3, 18);
  sheet.setColumnWidth(4, 18);
  sheet.setColumnWidth(5, 14);
  sheet.setColumnWidth(6, 14);

  _writeBanner(sheet, '$bizName — BUKU KASBON', 'Periode: $period', 7);
  _writeHeaderRow(sheet, 3, <String>[
    'Kontak',
    'Jenis',
    'Nominal Pokok',
    'Terbayar',
    'Sisa Kasbon',
    'Jatuh Tempo',
    'Status',
  ]);

  var r = 4;
  var totalSisa = 0;
  for (final raw in debts) {
    final m = raw as Map<String, dynamic>;
    final sisa = _asInt(m['sisa']);
    final status = (m['status'] as String?) ?? '';
    totalSisa += sisa;
    final fillHex = status == 'LUNAS' ? '#ECFDF5' : '#FFFBEB';

    final vals = <CellValue>[
      TextCellValue((m['kontak'] as String?) ?? ''),
      TextCellValue((m['jenis'] as String?) ?? ''),
      IntCellValue(_asInt(m['nominal_pokok'])),
      IntCellValue(_asInt(m['nominal_terbayar'])),
      IntCellValue(sisa),
      TextCellValue((m['jatuh_tempo'] as String?) ?? '-'),
      TextCellValue(status),
    ];
    for (var c = 0; c < vals.length; c++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r),
      );
      cell.value = vals[c];
      cell.cellStyle = _softFillStyle(fillHex, isMoney: c >= 2 && c <= 4);
    }
    r++;
  }

  final gt0 = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r));
  gt0.value = TextCellValue('GRAND TOTAL SISA KASBON');
  gt0.cellStyle = _grandTotalLabelStyle;
  final gtSisa = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: r),
  );
  gtSisa.value = IntCellValue(totalSisa);
  gtSisa.cellStyle = _grandTotalMoneyStyle;
}

void _buildProductsSheet(
  Sheet sheet,
  String bizName,
  String period,
  List<dynamic> prods,
) {
  sheet.setColumnWidth(0, 26);
  sheet.setColumnWidth(1, 16);
  sheet.setColumnWidth(2, 12);
  sheet.setColumnWidth(3, 18);
  sheet.setColumnWidth(4, 18);
  sheet.setColumnWidth(5, 20);

  _writeBanner(sheet, '$bizName — PRODUK & STOK', 'Periode: $period', 6);
  _writeHeaderRow(sheet, 3, <String>[
    'Nama Produk',
    'Kategori',
    'Stok',
    'HPP Satuan',
    'Harga Jual',
    'Nilai Stok (HPP)',
  ]);

  var r = 4;
  var totalVal = 0;
  for (final raw in prods) {
    final m = raw as Map<String, dynamic>;
    final stok = _asInt(m['stok_saat_ini']);
    final hpp = _asInt(m['harga_beli_hpp']);
    final val = stok > 0 ? stok * hpp : 0;
    totalVal += val;
    final minStok = _asInt(m['stok_minimum']);
    final fillHex = stok <= minStok ? '#FFF1F2' : '#FFFFFF';

    final vals = <CellValue>[
      TextCellValue((m['nama'] as String?) ?? ''),
      TextCellValue((m['kategori_produk'] as String?) ?? 'Umum'),
      IntCellValue(stok),
      IntCellValue(hpp),
      IntCellValue(_asInt(m['harga_jual'])),
      IntCellValue(val),
    ];
    for (var c = 0; c < vals.length; c++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r),
      );
      cell.value = vals[c];
      cell.cellStyle = _softFillStyle(fillHex, isMoney: c >= 3);
    }
    r++;
  }

  final gt0 = sheet.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: r));
  gt0.value = TextCellValue('GRAND TOTAL NILAI STOK');
  gt0.cellStyle = _grandTotalLabelStyle;
  final gtVal = sheet.cell(
    CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: r),
  );
  gtVal.value = IntCellValue(totalVal);
  gtVal.cellStyle = _grandTotalMoneyStyle;
}

int _asInt(dynamic v) => (v as num?)?.toInt() ?? 0;
