import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/utils/pro_gate_helper.dart';
import '../../../data/models/receipt.dart';
import '../../../providers/business_provider.dart';
import '../../../providers/product_receipt_provider.dart';
import '../../../providers/settings_license_provider.dart';
import '../../../services/esc_pos_encoder.dart';
import '../../../services/receipt_pdf_service.dart';
import '../../../services/thermal_printer_service.dart';
import '../../../services/whatsapp_service.dart';
import '../printer/thermal_printer_screen.dart';
import 'widgets/receipt_printable_card.dart';

class ReceiptPreviewScreen extends StatefulWidget {
  const ReceiptPreviewScreen({super.key, required this.data});

  final ReceiptWithItems data;

  @override
  State<ReceiptPreviewScreen> createState() => _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState extends State<ReceiptPreviewScreen> {
  final GlobalKey _receiptKey = GlobalKey();
  final ThermalPrinterService _printerService = ThermalPrinterService();
  bool _busy = false;

  Future<void> _sharePng() async {
    setState(() => _busy = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final path = await WhatsAppService.captureBoundaryToPng(
        _receiptKey,
        filePrefix: widget.data.receipt.nomorBon,
      );
      if (path == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuat gambar nota.')),
        );
        return;
      }
      await WhatsAppService.shareFile(
        filePath: path,
        text: 'Nota Belanja ${widget.data.receipt.nomorBon}',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportPdf() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Ekspor Nota PDF Resmi',
    )) {
      return;
    }
    setState(() => _busy = true);
    try {
      final biz = context.read<BusinessProvider>().activeBusiness;
      final isPro = context.read<SettingsLicenseProvider>().isPro;
      final pdfPath = await ReceiptPdfService.generateReceiptPdf(
        data: widget.data,
        businessName: biz?.nama ?? 'Usaha Saya',
        businessAddress: biz?.alamat ?? '',
        businessWa: biz?.noWa ?? '',
        isPro: isPro,
      );
      await WhatsAppService.shareFile(
        filePath: pdfPath,
        text: 'Nota PDF ${widget.data.receipt.nomorBon}',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal ekspor PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _printThermal() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Cetak Printer Thermal Bluetooth',
    )) {
      return;
    }
    final settings = context.read<SettingsLicenseProvider>();
    var mac = settings.printerAddress;
    if (mac == null || mac.isEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const ThermalPrinterScreen(),
        ),
      );
      if (!mounted) return;
      mac = context.read<SettingsLicenseProvider>().printerAddress;
      if (mac == null || mac.isEmpty) return;
    }

    final biz = context.read<BusinessProvider>().activeBusiness;
    final bytes = EscPosEncoder.encodeReceipt(
      data: widget.data,
      businessName: biz?.nama ?? 'Usaha Saya',
      businessAddress: biz?.alamat ?? '',
      businessWa: biz?.noWa ?? '',
      paperWidthMm: settings.printerPaperWidthMm,
      isPro: settings.isPro,
    );

    setState(() => _busy = true);
    try {
      await _printerService.printRawBytes(macAddress: mac, bytes: bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nota ${widget.data.receipt.nomorBon} berhasil dicetak.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Bad state: ', '')),
          action: SnackBarAction(
            label: 'Atur Printer',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ThermalPrinterScreen(),
                ),
              );
            },
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmVoid() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Void Nota ${widget.data.receipt.nomorBon}?'),
        content: const Text(
          'Seluruh pemasukan dompet, catatan kasbon sisa, serta stok produk '
          'terkait nota ini akan dikembalikan otomatis.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: BonColors.expense),
            child: const Text('Ya, Void Nota'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<ProductReceiptProvider>().voidReceipt(
      widget.data.receipt.id,
      reason: 'Dibatalkan oleh pemilik',
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>().activeBusiness;
    final isPro = context.watch<SettingsLicenseProvider>().isPro;
    final isVoid = widget.data.receipt.isVoid;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.data.receipt.nomorBon),
        actions: <Widget>[
          if (!isVoid)
            IconButton(
              onPressed: _confirmVoid,
              icon: const Icon(
                Icons.block_rounded,
                color: BonColors.expense,
              ),
              tooltip: 'Void Nota',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: <Widget>[
          Center(
            child: ReceiptPrintableCard(
              boundaryKey: _receiptKey,
              business: biz,
              data: widget.data,
              isPro: isPro,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _busy ? null : _sharePng,
              icon: const Icon(Icons.chat_rounded, size: 18),
              label: const Text('Kirim Gambar Nota ke WhatsApp'),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _exportPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Ekspor PDF'),
                      if (!isPro) ...<Widget>[
                        const SizedBox(width: 4),
                        const ProCrownMiniBadge(compact: true),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _printThermal,
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Thermal BT'),
                      if (!isPro) ...<Widget>[
                        const SizedBox(width: 4),
                        const ProCrownMiniBadge(compact: true),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
