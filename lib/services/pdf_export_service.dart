import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/currency_formatter.dart';
import 'whatsapp_service.dart';

class PdfExportService {
  PdfExportService._();

  static Future<Uint8List?> tryLoadLogoBytes(String? logoPath) async {
    if (logoPath == null || logoPath.isEmpty) return null;
    try {
      final file = File(logoPath);
      if (await file.exists()) {
        return await file.readAsBytes();
      }
    } catch (_) {}
    return null;
  }

  static Future<Uint8List> generatePeriodPdfBytes(
    Map<String, dynamic> payload,
  ) {
    return compute(buildPeriodReportPdfBytes, payload);
  }

  static Future<Uint8List> generateKurPdfBytes(
    Map<String, dynamic> payload,
  ) {
    return compute(buildKurPackagePdfBytes, payload);
  }

  static Future<void> saveAndSharePdf({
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

Future<Uint8List> buildPeriodReportPdfBytes(
  Map<String, dynamic> payload,
) async {
  return _buildFinancialPdf(payload, isKurPackage: false);
}

Future<Uint8List> buildKurPackagePdfBytes(
  Map<String, dynamic> payload,
) async {
  return _buildFinancialPdf(payload, isKurPackage: true);
}

Future<Uint8List> _buildFinancialPdf(
  Map<String, dynamic> payload, {
  required bool isKurPackage,
}) async {
  final doc = pw.Document();
  const emerald = PdfColor.fromInt(0xFF059669);
  const lightMint = PdfColor.fromInt(0xFFF6F9F8);
  const border = PdfColor.fromInt(0xFFE2ECE8);
  const muted = PdfColor.fromInt(0xFF64748B);

  final bizName = (payload['businessName'] as String?) ?? 'Usaha Saya';
  final bizAddr = (payload['businessAddress'] as String?) ?? '';
  final bizWa = (payload['businessWa'] as String?) ?? '';
  final periodLabel = (payload['periodLabel'] as String?) ?? '-';
  final genDate = (payload['generatedDate'] as String?) ?? '';
  final logoBytes = payload['logoBytes'] as Uint8List?;
  final pl = (payload['profitLoss'] as Map<String, dynamic>?) ??
      const <String, dynamic>{};
  final cf = (payload['cashflow'] as Map<String, dynamic>?) ??
      const <String, dynamic>{};
  final bs = (payload['balanceSheet'] as Map<String, dynamic>?) ??
      const <String, dynamic>{};
  final breakdown = (pl['breakdown'] as List<dynamic>?) ?? const <dynamic>[];
  final stability =
      (payload['monthlyStability'] as List<dynamic>?) ?? const <dynamic>[];

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) {
        return <pw.Widget>[
          _buildPdfHeader(
            bizName: bizName,
            bizAddr: bizAddr,
            bizWa: bizWa,
            title: isKurPackage
                ? 'BERKAS LAPORAN KEUANGAN SIAP PENGAJUAN KUR'
                : 'LAPORAN KEUANGAN USAHA RESMI',
            periodLabel: periodLabel,
            genDate: genDate,
            logoBytes: logoBytes,
            emerald: emerald,
            muted: muted,
          ),
          pw.Divider(color: emerald, thickness: 1.2),
          pw.SizedBox(height: 10),
          if (isKurPackage && stability.isNotEmpty) ...<pw.Widget>[
            _sectionTitle('1. Stabilitas Omzet & Laba Bulanan', emerald),
            pw.SizedBox(height: 6),
            _buildStabilityTable(stability, emerald, lightMint, border),
            pw.SizedBox(height: 14),
          ],
          _sectionTitle(
            isKurPackage ? '2. Laporan Laba Rugi' : '1. Laporan Laba Rugi',
            emerald,
          ),
          pw.SizedBox(height: 6),
          _keyValueTable(<List<String>>[
            <String>['Omzet Bruto', _rp(pl['omzetBruto'])],
            <String>['Potongan MDR / Layanan', _rp(-(pl['totalMdr'] ?? 0))],
            <String>['Omzet Bersih', _rp(pl['omzetBersih'])],
            <String>['HPP / Belanja Modal', _rp(-(pl['totalHpp'] ?? 0))],
            <String>['Laba Kotor', _rp(pl['labaKotor'])],
            <String>['Beban Operasional', _rp(-(pl['bebanOperasional'] ?? 0))],
            <String>['LABA BERSIH USAHA', _rp(pl['labaBersih'])],
          ], border, lightMint),
          if (breakdown.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 8),
            pw.Text(
              'Rincian Pengeluaran per Kategori:',
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            _keyValueTable(
              breakdown.map((b) {
                final m = b as Map<String, dynamic>;
                return <String>[
                  '${m['nama']} (${m['kelompok']})',
                  _rp(m['total']),
                ];
              }).toList(),
              border,
              lightMint,
            ),
          ],
          pw.SizedBox(height: 14),
          _sectionTitle(
            isKurPackage ? '3. Laporan Arus Kas' : '2. Laporan Arus Kas',
            emerald,
          ),
          pw.SizedBox(height: 6),
          _keyValueTable(<List<String>>[
            <String>['Kas Masuk Operasional', _rp(cf['operasionalMasuk'])],
            <String>['Kas Keluar Operasional', _rp(-(cf['operasionalKeluar'] ?? 0))],
            <String>['Arus Kas Operasional', _rp(cf['arusKasOperasional'])],
            <String>['Suntik Modal Pemilik', _rp(cf['suntikModal'])],
            <String>['Ambil Pribadi (Prive)', _rp(-(cf['privePemilik'] ?? 0))],
            <String>['Saldo Awal Periode', _rp(cf['saldoAwalPeriode'])],
            <String>['SALDO AKHIR PERIODE', _rp(cf['saldoAkhirPeriode'])],
          ], border, lightMint),
          pw.SizedBox(height: 14),
          _sectionTitle(
            isKurPackage ? '4. Neraca Usaha Sederhana' : '3. Neraca Usaha Sederhana',
            emerald,
          ),
          pw.SizedBox(height: 6),
          _keyValueTable(<List<String>>[
            <String>['Kas Tunai', _rp(bs['kasTunai'])],
            <String>['Rekening Bank', _rp(bs['saldoBank'])],
            <String>['QRIS / E-Wallet', _rp(bs['saldoEwallet'])],
            <String>['Piutang Pelanggan (Kasbon)', _rp(bs['totalPiutang'])],
            <String>['Nilai Stok Barang (HPP)', _rp(bs['nilaiStokHpp'])],
            <String>['TOTAL ASET', _rp(bs['totalAset'])],
            <String>['Utang Supplier / Kewajiban', _rp(-(bs['totalUtang'] ?? 0))],
            <String>['KEKAYAAN BERSIH USAHA', _rp(bs['kekayaanBersih'])],
          ], border, lightMint),
          pw.SizedBox(height: 28),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: <pw.Widget>[
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: <pw.Widget>[
                  pw.Text(
                    'Mengetahui, Pemilik Usaha',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.SizedBox(height: 44),
                  pw.Container(width: 150, height: 1, color: muted),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    bizName,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ];
      },
    ),
  );

  return doc.save();
}

pw.Widget _buildPdfHeader({
  required String bizName,
  required String bizAddr,
  required String bizWa,
  required String title,
  required String periodLabel,
  required String genDate,
  required Uint8List? logoBytes,
  required PdfColor emerald,
  required PdfColor muted,
}) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: <pw.Widget>[
      if (logoBytes != null && logoBytes.isNotEmpty) ...<pw.Widget>[
        pw.ClipRRect(
          horizontalRadius: 6,
          verticalRadius: 6,
          child: pw.Image(
            pw.MemoryImage(logoBytes),
            width: 44,
            height: 44,
            fit: pw.BoxFit.cover,
          ),
        ),
        pw.SizedBox(width: 10),
      ],
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Text(
              bizName,
              style: pw.TextStyle(
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
                color: emerald,
              ),
            ),
            if (bizAddr.isNotEmpty)
              pw.Text(bizAddr, style: pw.TextStyle(fontSize: 9, color: muted)),
            if (bizWa.isNotEmpty)
              pw.Text(
                'WA: $bizWa',
                style: pw.TextStyle(fontSize: 9, color: muted),
              ),
          ],
        ),
      ),
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: <pw.Widget>[
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            'Periode: $periodLabel',
            style: pw.TextStyle(fontSize: 9, color: muted),
          ),
          pw.Text(
            'Dicetak: $genDate',
            style: pw.TextStyle(fontSize: 8, color: muted),
          ),
        ],
      ),
    ],
  );
}

pw.Widget _sectionTitle(String text, PdfColor color) {
  return pw.Text(
    text,
    style: pw.TextStyle(
      fontSize: 11,
      fontWeight: pw.FontWeight.bold,
      color: color,
    ),
  );
}

pw.Widget _keyValueTable(
  List<List<String>> rows,
  PdfColor border,
  PdfColor lightMint,
) {
  return pw.Table(
    border: pw.TableBorder.all(color: border, width: 0.7),
    columnWidths: const <int, pw.TableColumnWidth>{
      0: pw.FlexColumnWidth(3),
      1: pw.FlexColumnWidth(2),
    },
    children: rows.asMap().entries.map((entry) {
      final isLast = entry.key == rows.length - 1;
      final row = entry.value;
      return pw.TableRow(
        decoration: isLast ? pw.BoxDecoration(color: lightMint) : null,
        children: <pw.Widget>[
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: pw.Text(
              row[0],
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: isLast ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: pw.Text(
              row[1],
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: isLast ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      );
    }).toList(),
  );
}

pw.Widget _buildStabilityTable(
  List<dynamic> stability,
  PdfColor emerald,
  PdfColor lightMint,
  PdfColor border,
) {
  return pw.Table(
    border: pw.TableBorder.all(color: border, width: 0.7),
    children: <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: emerald),
        children: <String>['Bulan', 'Pemasukan', 'Pengeluaran', 'Laba Bersih']
            .map(
              (h) => pw.Padding(
                padding: const pw.EdgeInsets.all(6),
                child: pw.Text(
                  h,
                  textAlign: h == 'Bulan' ? pw.TextAlign.left : pw.TextAlign.right,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
            )
            .toList(),
      ),
      ...stability.map((item) {
        final m = item as Map<String, dynamic>;
        return pw.TableRow(
          decoration: pw.BoxDecoration(color: lightMint),
          children: <pw.Widget>[
            _cellText((m['label'] as String?) ?? '-', alignLeft: true),
            _cellText(_rp(m['masuk'])),
            _cellText(_rp(m['keluar'])),
            _cellText(_rp(m['laba']), bold: true),
          ],
        );
      }),
    ],
  );
}

pw.Widget _cellText(
  String text, {
  bool alignLeft = false,
  bool bold = false,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: pw.Text(
      text,
      textAlign: alignLeft ? pw.TextAlign.left : pw.TextAlign.right,
      style: pw.TextStyle(
        fontSize: 9,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );
}

String _rp(dynamic value) {
  final numVal = (value as num?)?.toInt() ?? 0;
  return CurrencyFormatter.formatRp(numVal);
}
