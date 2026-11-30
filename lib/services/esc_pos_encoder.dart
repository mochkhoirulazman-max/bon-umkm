import 'dart:convert';
import 'dart:typed_data';

import '../core/utils/currency_formatter.dart';
import '../core/utils/date_helper.dart';
import '../data/models/receipt.dart';

/// Pure-Dart ESC/POS byte encoder supporting 58mm (32 chars) and 80mm (48 chars).
class EscPosEncoder {
  EscPosEncoder._();

  static const List<int> cmdInit = <int>[0x1B, 0x40];
  static const List<int> cmdAlignLeft = <int>[0x1B, 0x61, 0x00];
  static const List<int> cmdAlignCenter = <int>[0x1B, 0x61, 0x01];
  static const List<int> cmdAlignRight = <int>[0x1B, 0x61, 0x02];
  static const List<int> cmdBoldOn = <int>[0x1B, 0x45, 0x01];
  static const List<int> cmdBoldOff = <int>[0x1B, 0x45, 0x00];
  static const List<int> cmdDoubleSizeOn = <int>[0x1D, 0x21, 0x11];
  static const List<int> cmdNormalSize = <int>[0x1D, 0x21, 0x00];
  static const List<int> cmdFeedLines = <int>[0x1B, 0x64, 0x04];
  static const List<int> cmdPartialCut = <int>[0x1D, 0x56, 0x42, 0x00];

  static int columnsForWidth(int paperWidthMm) {
    return paperWidthMm >= 80 ? 48 : 32;
  }

  static String divider(int width, {String ch = '-'}) {
    return ch * width;
  }

  static String formatLeftRight(String left, String right, int width) {
    final safeLeft = sanitizeAscii(left);
    final safeRight = sanitizeAscii(right);
    if (safeLeft.length + safeRight.length + 1 <= width) {
      final spaces = width - safeLeft.length - safeRight.length;
      return '$safeLeft${' ' * spaces}$safeRight';
    }
    final maxLeft = (width - safeRight.length - 1).clamp(1, width);
    final trimmedLeft = safeLeft.length > maxLeft
        ? safeLeft.substring(0, maxLeft)
        : safeLeft;
    final spaces = (width - trimmedLeft.length - safeRight.length).clamp(1, width);
    return '$trimmedLeft${' ' * spaces}$safeRight';
  }

  static List<String> wrapText(String text, int width) {
    final safe = sanitizeAscii(text);
    if (safe.isEmpty) return const <String>[];
    if (safe.length <= width) return <String>[safe];

    final lines = <String>[];
    final words = safe.split(RegExp(r'\s+'));
    final current = StringBuffer();
    for (final word in words) {
      if (word.isEmpty) continue;
      if (current.isEmpty) {
        if (word.length <= width) {
          current.write(word);
        } else {
          var idx = 0;
          while (idx < word.length) {
            final end = (idx + width).clamp(0, word.length);
            lines.add(word.substring(idx, end));
            idx = end;
          }
        }
      } else if (current.length + 1 + word.length <= width) {
        current
          ..write(' ')
          ..write(word);
      } else {
        lines.add(current.toString());
        current.clear();
        if (word.length <= width) {
          current.write(word);
        } else {
          var idx = 0;
          while (idx < word.length) {
            final end = (idx + width).clamp(0, word.length);
            lines.add(word.substring(idx, end));
            idx = end;
          }
        }
      }
    }
    if (current.isNotEmpty) {
      lines.add(current.toString());
    }
    return lines;
  }

  static String sanitizeAscii(String input) {
    final normalized = input
        .replaceAll('\u2022', '*')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"');
    final out = StringBuffer();
    for (final code in normalized.codeUnits) {
      if (code >= 0x20 && code <= 0x7E) {
        out.writeCharCode(code);
      } else if (code == 0x0A || code == 0x0D || code == 0x09) {
        out.write(' ');
      }
    }
    return out.toString().trim();
  }

  static void _writeLine(BytesBuilder builder, String text) {
    builder.add(ascii.encode('${sanitizeAscii(text)}\n'));
  }

  static Uint8List encodeReceipt({
    required ReceiptWithItems data,
    required String businessName,
    String businessAddress = '',
    String businessWa = '',
    int paperWidthMm = 58,
    bool isPro = false,
  }) {
    final width = columnsForWidth(paperWidthMm);
    final sep = divider(width);
    final eqSep = divider(width, ch: '=');
    final receipt = data.receipt;
    final b = BytesBuilder(copy: false);

    b.add(cmdInit);
    b.add(cmdAlignCenter);
    b.add(cmdBoldOn);
    if (paperWidthMm >= 80) {
      b.add(cmdDoubleSizeOn);
      _writeLine(b, businessName.isEmpty ? 'USAHAKU' : businessName);
      b.add(cmdNormalSize);
    } else {
      for (final line in wrapText(
        businessName.isEmpty ? 'USAHAKU' : businessName,
        width,
      )) {
        _writeLine(b, line);
      }
    }
    b.add(cmdBoldOff);

    if (businessAddress.trim().isNotEmpty) {
      for (final line in wrapText(businessAddress, width)) {
        _writeLine(b, line);
      }
    }
    if (businessWa.trim().isNotEmpty) {
      _writeLine(b, 'WA: ${sanitizeAscii(businessWa)}');
    }

    b.add(cmdAlignLeft);
    _writeLine(b, eqSep);

    final datePart = DateHelper.formatTimeFromIso(receipt.createdAt);
    final createdDate = DateTime.tryParse(receipt.createdAt)?.toLocal();
    final dateStr = createdDate != null
        ? DateHelper.formatShortDate(DateHelper.toLocalDateKey(createdDate))
        : '';
    _writeLine(b, formatLeftRight('No: ${receipt.nomorBon}', datePart, width));
    if (dateStr.isNotEmpty) {
      _writeLine(b, formatLeftRight('Tanggal', dateStr, width));
    }
    if (data.contactName != null && data.contactName!.trim().isNotEmpty) {
      _writeLine(
        b,
        formatLeftRight('Pelanggan', data.contactName!, width),
      );
    }
    _writeLine(
      b,
      formatLeftRight(
        'Status',
        receipt.isVoid ? 'VOID (BATAL)' : receipt.statusBayar.label,
        width,
      ),
    );
    _writeLine(b, sep);

    for (final item in data.items) {
      for (final line in wrapText(item.namaItem, width)) {
        _writeLine(b, line);
      }
      final qtyDetail =
          '${item.qty} x ${CurrencyFormatter.formatNumber(item.hargaSatuan)}';
      final totalStr = CurrencyFormatter.formatNumber(item.lineTotal);
      _writeLine(b, formatLeftRight('  $qtyDetail', totalStr, width));
      if (item.diskonItem > 0) {
        _writeLine(
          b,
          formatLeftRight(
            '  Diskon item',
            '-${CurrencyFormatter.formatNumber(item.diskonItem)}',
            width,
          ),
        );
      }
    }

    _writeLine(b, sep);
    _writeLine(
      b,
      formatLeftRight(
        'Subtotal',
        CurrencyFormatter.formatRp(receipt.subtotal),
        width,
      ),
    );
    if (receipt.diskon > 0) {
      _writeLine(
        b,
        formatLeftRight(
          'Diskon Nota',
          '-${CurrencyFormatter.formatRp(receipt.diskon)}',
          width,
        ),
      );
    }
    if (receipt.ongkir > 0) {
      _writeLine(
        b,
        formatLeftRight(
          'Ongkir',
          CurrencyFormatter.formatRp(receipt.ongkir),
          width,
        ),
      );
    }
    if (receipt.pajak > 0) {
      _writeLine(
        b,
        formatLeftRight(
          'Pajak',
          CurrencyFormatter.formatRp(receipt.pajak),
          width,
        ),
      );
    }

    b.add(cmdBoldOn);
    _writeLine(
      b,
      formatLeftRight(
        'TOTAL',
        CurrencyFormatter.formatRp(receipt.totalAkhir),
        width,
      ),
    );
    b.add(cmdBoldOff);

    _writeLine(
      b,
      formatLeftRight(
        'Dibayar',
        CurrencyFormatter.formatRp(receipt.dibayar),
        width,
      ),
    );
    if (receipt.sisaTagihan > 0) {
      _writeLine(
        b,
        formatLeftRight(
          'Sisa Tagihan',
          CurrencyFormatter.formatRp(receipt.sisaTagihan),
          width,
        ),
      );
    }

    _writeLine(b, eqSep);
    b.add(cmdAlignCenter);
    final footer = receipt.footerNote.trim().isNotEmpty
        ? receipt.footerNote
        : 'Terima kasih sudah berbelanja!';
    for (final line in wrapText(footer, width)) {
      _writeLine(b, line);
    }
    if (!isPro) {
      _writeLine(b, 'Dicetak oleh BON UMKM');
    }

    b.add(cmdFeedLines);
    b.add(cmdPartialCut);
    return b.toBytes();
  }

  static Uint8List encodeTestPage({
    required String businessName,
    int paperWidthMm = 58,
  }) {
    final width = columnsForWidth(paperWidthMm);
    final b = BytesBuilder(copy: false);
    b.add(cmdInit);
    b.add(cmdAlignCenter);
    b.add(cmdBoldOn);
    _writeLine(b, 'TES PRINTER BON UMKM');
    b.add(cmdBoldOff);
    for (final line in wrapText(
      businessName.isEmpty ? 'Usaha Saya' : businessName,
      width,
    )) {
      _writeLine(b, line);
    }
    _writeLine(b, divider(width));
    b.add(cmdAlignLeft);
    _writeLine(b, formatLeftRight('Lebar Kertas', '${paperWidthMm}mm', width));
    _writeLine(b, formatLeftRight('Lebar Kolom', '$width kar', width));
    _writeLine(b, formatLeftRight('Contoh Item x1', 'Rp 15.000', width));
    _writeLine(b, divider(width));
    b.add(cmdAlignCenter);
    b.add(cmdBoldOn);
    _writeLine(b, 'Koneksi Bluetooth OK!');
    b.add(cmdBoldOff);
    b.add(cmdFeedLines);
    b.add(cmdPartialCut);
    return b.toBytes();
  }
}
