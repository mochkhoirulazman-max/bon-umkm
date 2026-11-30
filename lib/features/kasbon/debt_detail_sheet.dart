import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/debt.dart';
import '../../providers/business_provider.dart';
import '../../providers/debt_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../../services/whatsapp_service.dart';
import 'debt_payment_sheet.dart';
import 'widgets/kasbon_share_card.dart';

class DebtDetailSheet extends StatefulWidget {
  const DebtDetailSheet({super.key, required this.item});

  final DebtWithContact item;

  static Future<void> show(BuildContext context, DebtWithContact item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DebtDetailSheet(item: item),
    );
  }

  @override
  State<DebtDetailSheet> createState() => _DebtDetailSheetState();
}

class _DebtDetailSheetState extends State<DebtDetailSheet> {
  final GlobalKey _cardKey = GlobalKey();
  List<DebtPayment> _payments = <DebtPayment>[];
  bool _loading = true;
  bool _sharingImage = false;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    final list = await context.read<DebtProvider>().getDebtPayments(
      widget.item.debt.id,
    );
    if (!mounted) return;
    setState(() {
      _payments = list;
      _loading = false;
    });
  }

  Future<void> _copyWaText() async {
    final bizName =
        context.read<BusinessProvider>().activeBusiness?.nama ?? 'Usaha Saya';
    final text = WhatsAppService.buildKasbonReminderText(
      item: widget.item,
      payments: _payments,
      businessName: bizName,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Teks tagihan disalin ke clipboard.')),
    );
  }

  Future<void> _sendWaDirect() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Kirim WA Tagihan 1-Klik',
      reason: 'Gunakan Salin Teks secara gratis, atau upgrade BON PRO untuk Kirim WA 1-Klik.',
    )) {
      return;
    }
    final bizName =
        context.read<BusinessProvider>().activeBusiness?.nama ?? 'Usaha Saya';
    final text = WhatsAppService.buildKasbonReminderText(
      item: widget.item,
      payments: _payments,
      businessName: bizName,
    );
    final opened = await WhatsAppService.openWhatsAppChat(
      phone: widget.item.contactWa,
      message: text,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
      );
    }
  }

  Future<void> _shareCardImage() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Bagikan Kartu Gambar Kasbon (PNG)',
    )) {
      return;
    }
    setState(() => _sharingImage = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final path = await WhatsAppService.captureBoundaryToPng(
        _cardKey,
        filePrefix: 'kasbon_${widget.item.contactName.replaceAll(' ', '_')}',
      );
      if (path == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuat gambar kartu kasbon.')),
        );
        return;
      }
      await WhatsAppService.shareFile(
        filePath: path,
        text: 'Kartu Rincian Kasbon ${widget.item.contactName}',
      );
    } finally {
      if (mounted) {
        setState(() => _sharingImage = false);
      }
    }
  }

  Future<void> _confirmVoidPayment(DebtPayment p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Cicilan Ini?'),
        content: Text(
          'Cicilan ${CurrencyFormatter.formatRp(p.nominal)} akan dibatalkan '
          'dan saldo dompet dikembalikan.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: BonColors.expense),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<DebtProvider>().voidDebtPayment(p.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _confirmVoidDebt() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Void Catatan Kasbon?'),
        content: const Text(
          'Catatan kasbon dan seluruh transaksi cicilannya akan dibatalkan '
          'serta saldo kas dikembalikan.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: BonColors.expense),
            child: const Text('Ya, Void Kasbon'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.read<DebtProvider>().voidDebt(widget.item.debt.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final debt = widget.item.debt;
    final bizName =
        context.watch<BusinessProvider>().activeBusiness?.nama ?? 'Usaha Saya';
    final textSecondary = BonColors.textSecondaryOf(context);
    final isPaid = debt.status == DebtStatus.lunas;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.55,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: KasbonShareCard(
                boundaryKey: _cardKey,
                businessName: bizName,
                item: widget.item,
                payments: _payments,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copyWaText,
                    icon: const Icon(Icons.copy_rounded, size: 17),
                    label: const Text('Salin Teks'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _sendWaDirect,
                    icon: const Icon(Icons.chat_rounded, size: 17),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text('Kirim WA'),
                        if (!context
                            .watch<SettingsLicenseProvider>()
                            .hasProAccess) ...<Widget>[
                          const SizedBox(width: 4),
                          const ProCrownMiniBadge(compact: true),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _sharingImage ? null : _shareCardImage,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _sharingImage
                          ? 'Menyiapkan Gambar...'
                          : 'Bagikan Kartu Gambar (PNG)',
                    ),
                    if (!context
                        .watch<SettingsLicenseProvider>()
                        .hasProAccess) ...<Widget>[
                      const SizedBox(width: 6),
                      const ProCrownMiniBadge(compact: true),
                    ],
                  ],
                ),
              ),
            ),
            if (!isPaid) ...<Widget>[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    DebtPaymentSheet.show(context, widget.item);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BonColors.receivable,
                  ),
                  icon: const Icon(Icons.payments_outlined, size: 18),
                  label: const Text('Bayar Cicilan / Lunasi'),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'Riwayat Pembayaran Cicilan',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_payments.isEmpty)
              BonCard(
                child: Text(
                  'Belum ada pembayaran cicilan.',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              )
            else
              ..._payments.map((p) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BonCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                CurrencyFormatter.formatRp(p.nominal),
                                style: BonTheme.moneyStyle(
                                  const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: BonColors.income,
                                  ),
                                ),
                              ),
                              Text(
                                '${DateHelper.formatShortDate(p.tanggalLokal)} • ${p.walletName}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _confirmVoidPayment(p),
                          icon: const Icon(
                            Icons.undo_rounded,
                            color: BonColors.expense,
                            size: 20,
                          ),
                          tooltip: 'Batalkan Cicilan',
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _confirmVoidDebt,
              icon: const Icon(
                Icons.block_rounded,
                size: 18,
                color: BonColors.expense,
              ),
              label: const Text(
                'Void / Batalkan Catatan Kasbon',
                style: TextStyle(color: BonColors.expense),
              ),
            ),
          ],
        );
      },
    );
  }
}
