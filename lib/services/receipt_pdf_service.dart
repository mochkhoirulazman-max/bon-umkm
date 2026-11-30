import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/utils/currency_formatter.dart';
import '../core/utils/date_helper.dart';
import '../data/models/receipt.dart';

class ReceiptPdfLine {
  const ReceiptPdfLine({
    required this.nama,
    required this.qty,
    required this.hargaSatuan,
    required this.diskonItem,
    required this.lineTotal,
  });

  final String nama;
  final int qty;
  final int hargaSatuan;
  final int diskonItem;
  final int lineTotal;
}

class ReceiptPdfInput {
  const ReceiptPdfInput({
    required this.businessName,
    required this.businessAddress,
    required this.businessWa,
    required this.nomorBon,
    required this.tanggalText,
    required this.customerName,
    required this.statusLabel,
    required this.subtotal,
    required this.diskon,
    required this.ongkir,
    required this.pajak,
    required this.totalAkhir,
    required this.dibayar,
    required this.sisaTagihan,
    required this.catatan,
    required this.footerNote,
    required this.showWatermark,
    required this.lines,
  });

  final String businessName;
  final String businessAddress;
  final String businessWa;
  final String nomorBon;
  final String tanggalText;
  final String customerName;
  final String statusLabel;
  final int subtotal;
  final int diskon;
  final int ongkir;
  final int pajak;
  final int totalAkhir;
  final int dibayar;
  final int sisaTagihan;
  final String catatan;
  final String footerNote;
  final bool showWatermark;
  final List<ReceiptPdfLine> lines;
}

class ReceiptPdfService {
  ReceiptPdfService._();

  static Future<String> generateReceiptPdf({
    required ReceiptWithItems data,
    required String businessName,
    required String businessAddress,
    required String businessWa,
    required bool isPro,
  }) async {
    final r = data.receipt;
    final datePart = r.createdAt.length >= 10
        ? DateHelper.formatShortDate(r.createdAt.substring(0, 10))
        : r.createdAt;

    final input = ReceiptPdfInput(
      businessName: businessName,
      businessAddress: businessAddress,
      businessWa: businessWa,
      nomorBon: r.nomorBon,
      tanggalText: datePart,
      customerName: data.contactName ?? 'Pelanggan Umum',
      statusLabel: r.isVoid ? 'VOID' : r.statusBayar.label,
      subtotal: r.subtotal,
      diskon: r.diskon,
      ongkir: r.ongkir,
      pajak: r.pajak,
      totalAkhir: r.totalAkhir,
      dibayar: r.dibayar,
      sisaTagihan: r.sisaTagihan,
      catatan: r.catatan,
      footerNote: r.footerNote,
      showWatermark: !isPro,
      lines: data.items
          .map(
            (it) => ReceiptPdfLine(
              nama: it.namaItem,
              qty: it.qty,
              hargaSatuan: it.hargaSatuan,
              diskonItem: it.diskonItem,
              lineTotal: it.lineTotal,
            ),
          )
          .toList(),
    );

    final bytes = await compute(_buildReceiptPdfBytes, input);
    final tempDir = await getTemporaryDirectory();
    final safeBon = r.nomorBon.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final filePath = p.join(tempDir.path, '$safeBon.pdf');
    await File(filePath).writeAsBytes(bytes, flush: true);
    return filePath;
  }
}

Future<Uint8List> _buildReceiptPdfBytes(ReceiptPdfInput input) async {
  final doc = pw.Document();
  const emerald = PdfColor.fromInt(0xFF059669);
  const slate = PdfColor.fromInt(0xFF0F172A);
  const muted = PdfColor.fromInt(0xFF64748B);
  const border = PdfColor.fromInt(0xFFE2ECE8);

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(22),
      build: (ctx) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: <pw.Widget>[
                      pw.Text(
                        input.businessName,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: slate,
                        ),
                      ),
                      if (input.businessAddress.isNotEmpty)
                        pw.Text(
                          input.businessAddress,
                          style: const pw.TextStyle(fontSize: 9, color: muted),
                        ),
                      if (input.businessWa.isNotEmpty)
                        pw.Text(
                          'WA: ${input.businessWa}',
                          style: const pw.TextStyle(fontSize: 9, color: muted),
                        ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    color: emerald,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    input.statusLabel,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Divider(color: border),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: <pw.Widget>[
                pw.Text(
                  'No: ${input.nomorBon}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: slate,
                  ),
                ),
                pw.Text(
                  input.tanggalText,
                  style: const pw.TextStyle(fontSize: 9, color: muted),
                ),
              ],
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              'Kepada: ${input.customerName}',
              style: const pw.TextStyle(fontSize: 9, color: slate),
            ),
            pw.SizedBox(height: 10),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 6),
              color: const PdfColor.fromInt(0xFFF6F9F8),
              child: pw.Row(
                children: <pw.Widget>[
                  pw.Expanded(
                    flex: 5,
                    child: pw.Text(
                      'Item',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      'Qty',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      'Total',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ...input.lines.map((line) {
              return pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  vertical: 5,
                  horizontal: 6,
                ),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: border)),
                ),
                child: pw.Row(
                  children: <pw.Widget>[
                    pw.Expanded(
                      flex: 5,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: <pw.Widget>[
                          pw.Text(
                            line.nama,
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                          pw.Text(
                            '@ ${CurrencyFormatter.formatRp(line.hargaSatuan)}'
                            '${line.diskonItem > 0 ? ' (-${CurrencyFormatter.formatRp(line.diskonItem)})' : ''}',
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '${line.qty}',
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        CurrencyFormatter.formatRp(line.lineTotal),
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            pw.SizedBox(height: 10),
            _pdfAmountRow('Subtotal', input.subtotal),
            if (input.diskon > 0) _pdfAmountRow('Diskon Nota', -input.diskon),
            if (input.ongkir > 0) _pdfAmountRow('Ongkos Kirim', input.ongkir),
            if (input.pajak > 0) _pdfAmountRow('Pajak', input.pajak),
            pw.Divider(color: border),
            _pdfAmountRow('TOTAL', input.totalAkhir, bold: true),
            _pdfAmountRow('Dibayar', input.dibayar),
            if (input.sisaTagihan > 0)
              _pdfAmountRow('Sisa Kasbon', input.sisaTagihan, bold: true),
            if (input.catatan.isNotEmpty) ...<pw.Widget>[
              pw.SizedBox(height: 8),
              pw.Text(
                'Catatan: ${input.catatan}',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
            ],
            pw.Spacer(),
            if (input.footerNote.isNotEmpty)
              pw.Center(
                child: pw.Text(
                  input.footerNote,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 9, color: slate),
                ),
              ),
            if (input.showWatermark) ...<pw.Widget>[
              pw.SizedBox(height: 6),
              pw.Center(
                child: pw.Text(
                  'Dibuat dengan Aplikasi BON',
                  style: const pw.TextStyle(fontSize: 8, color: muted),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );

  return doc.save();
}

pw.Widget _pdfAmountRow(String label, int amount, {bool bold = false}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: <pw.Widget>[
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: bold ? 10 : 9,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          CurrencyFormatter.formatRp(amount),
          style: pw.TextStyle(
            fontSize: bold ? 10 : 9,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ],
    ),
  );
}
