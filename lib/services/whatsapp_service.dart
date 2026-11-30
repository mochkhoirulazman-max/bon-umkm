import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/utils/currency_formatter.dart';
import '../core/utils/date_helper.dart';
import '../data/models/debt.dart';

class WhatsAppService {
  WhatsAppService._();

  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('0')) {
      return '62${digits.substring(1)}';
    }
    if (digits.startsWith('8')) {
      return '62$digits';
    }
    return digits;
  }

  static String buildKasbonReminderText({
    required DebtWithContact item,
    required List<DebtPayment> payments,
    required String businessName,
  }) {
    final debt = item.debt;
    final buf = StringBuffer()
      ..writeln('Assalamualaikum / Halo Kak *${item.contactName}*,')
      ..writeln(
        'Berikut rincian catatan ${debt.jenis == DebtType.piutang ? 'kasbon' : 'pembayaran'} '
        'di *$businessName*:',
      )
      ..writeln('')
      ..writeln('• Nominal Pokok: ${CurrencyFormatter.formatRp(debt.nominalPokok)}')
      ..writeln('• Sudah Dibayar: ${CurrencyFormatter.formatRp(debt.nominalTerbayar)}')
      ..writeln('• *Sisa Tagihan: ${CurrencyFormatter.formatRp(debt.sisaKasbon)}*');

    if (debt.tanggalJatuhTempo != null && debt.tanggalJatuhTempo!.isNotEmpty) {
      buf.writeln(
        '• Jatuh Tempo: ${DateHelper.formatShortDate(debt.tanggalJatuhTempo!)}',
      );
    }

    if (payments.isNotEmpty) {
      buf.writeln('');
      buf.writeln('Riwayat Cicilan Terakhir:');
      for (final p in payments.take(5)) {
        buf.writeln(
          '- ${DateHelper.formatShortDate(p.tanggalLokal)}: '
          '${CurrencyFormatter.formatRp(p.nominal)}',
        );
      }
    }

    if (debt.catatan.isNotEmpty) {
      buf.writeln('');
      buf.writeln('Catatan: ${debt.catatan}');
    }

    buf
      ..writeln('')
      ..writeln(
        'Terima kasih banyak atas kerja samanya. Mohon konfirmasi bila sudah melakukan pembayaran.',
      );
    return buf.toString().trim();
  }

  static Future<bool> openWhatsAppChat({
    required String phone,
    required String message,
  }) async {
    final normalized = normalizePhone(phone);
    final encoded = Uri.encodeComponent(message);
    final candidates = normalized.isNotEmpty
        ? <String>[
            'whatsapp://send?phone=$normalized&text=$encoded',
            'https://wa.me/$normalized?text=$encoded',
            'https://api.whatsapp.com/send?phone=$normalized&text=$encoded',
          ]
        : <String>[
            'whatsapp://send?text=$encoded',
            'https://wa.me/?text=$encoded',
            'https://api.whatsapp.com/send?text=$encoded',
          ];

    for (final rawUrl in candidates) {
      try {
        final ok = await launchUrl(
          Uri.parse(rawUrl),
          mode: LaunchMode.externalApplication,
        );
        if (ok) return true;
      } catch (_) {
        // Lanjut ke lapisan URL berikutnya.
      }
    }
    await Clipboard.setData(ClipboardData(text: message));
    return false;
  }

  static Future<String?> captureBoundaryToPng(
    GlobalKey boundaryKey, {
    required String filePrefix,
  }) async {
    final renderObj = boundaryKey.currentContext?.findRenderObject();
    if (renderObj is! RenderRepaintBoundary) return null;

    final image = await renderObj.toImage(pixelRatio: 2.5);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return null;

    final tempDir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final filePath = p.join(tempDir.path, '${filePrefix}_$ts.png');
    final file = File(filePath);
    await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    return file.path;
  }

  static Future<void> shareFile({
    required String filePath,
    String? text,
  }) async {
    await Share.shareXFiles(
      <XFile>[XFile(filePath)],
      text: text,
    );
  }
}
