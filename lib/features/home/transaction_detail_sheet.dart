import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/transaction.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/settings_license_provider.dart';
import 'quick_entry_sheet.dart';

class TransactionDetailSheet extends StatelessWidget {
  const TransactionDetailSheet({super.key, required this.item});

  final TransactionWithMeta item;

  static Future<void> show(BuildContext context, TransactionWithMeta item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => TransactionDetailSheet(item: item),
    );
  }

  Future<void> _confirmVoid(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan (Void) Transaksi?'),
        content: const Text(
          'Jejak transaksi tetap tercatat di log audit dan saldo dompet '
          'akan dikembalikan otomatis.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: BonColors.expense),
            child: const Text('Ya, Void Transaksi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await context.read<CashbookProvider>().voidTransaction(
      item.tx.id,
      reason: 'Dibatalkan oleh pengguna',
    );
    if (!context.mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tx = item.tx;
    final hideBalance = context.watch<SettingsLicenseProvider>().hideBalance;
    final textSecondary = BonColors.textSecondaryOf(context);
    final canEdit = !tx.isVoid && tx.tipe != TransactionType.transfer;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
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
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    item.categoryName ?? tx.tipe.label,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: BonColors.emeraldStart.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tx.tipe.label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: BonColors.emeraldStart,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            BonCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: <Widget>[
                  _DetailRow(
                    label: 'Nominal Bruto',
                    value: CurrencyFormatter.formatRp(
                      tx.nominalBruto,
                      hide: hideBalance,
                    ),
                    isMoney: true,
                  ),
                  if (tx.biayaAdminMdr > 0) ...<Widget>[
                    const Divider(height: 16),
                    _DetailRow(
                      label: 'Biaya Layanan / MDR',
                      value: CurrencyFormatter.formatRp(
                        tx.biayaAdminMdr,
                        hide: hideBalance,
                      ),
                      isMoney: true,
                    ),
                  ],
                  const Divider(height: 16),
                  _DetailRow(
                    label: 'Nilai Bersih Dompet',
                    value: CurrencyFormatter.formatRp(
                      tx.nominalBersih,
                      hide: hideBalance,
                    ),
                    isMoney: true,
                    bold: true,
                  ),
                  const Divider(height: 16),
                  _DetailRow(
                    label: tx.tipe == TransactionType.transfer
                        ? 'Alur Dompet'
                        : 'Dompet',
                    value: tx.tipe == TransactionType.transfer &&
                            item.targetWalletName != null
                        ? '${item.walletName} -> ${item.targetWalletName}'
                        : item.walletName,
                  ),
                  const Divider(height: 16),
                  _DetailRow(
                    label: 'Tanggal & Jam',
                    value:
                        '${DateHelper.formatShortDate(tx.tanggalLokal)} • '
                        '${DateHelper.formatTimeFromIso(tx.waktuTransaksi)}',
                  ),
                  const Divider(height: 16),
                  _DetailRow(label: 'Operator', value: tx.operatorNama),
                  if (tx.catatan.isNotEmpty) ...<Widget>[
                    const Divider(height: 16),
                    _DetailRow(label: 'Catatan', value: tx.catatan),
                  ],
                ],
              ),
            ),
            if (tx.fotoNotaPath != null &&
                tx.fotoNotaPath!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                'Lampiran Foto Nota',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image(
                  image: ResizeImage(
                    FileImage(File(tx.fotoNotaPath!)),
                    width: 600,
                  ),
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 90,
                    width: double.infinity,
                    color: textSecondary.withValues(alpha: 0.1),
                    alignment: Alignment.center,
                    child: const Text('Foto nota tidak ditemukan di perangkat.'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: <Widget>[
                if (canEdit)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        QuickEntrySheet.show(
                          context,
                          initialType: tx.tipe,
                          editItem: item,
                        );
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  ),
                if (canEdit) const SizedBox(width: 10),
                if (!tx.isVoid)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _confirmVoid(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BonColors.expense,
                      ),
                      icon: const Icon(Icons.block_rounded, size: 18),
                      label: const Text('Void / Batal'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isMoney = false,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool isMoney;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final baseStyle = TextStyle(
      fontSize: 13,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 12, color: textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: isMoney ? BonTheme.moneyStyle(baseStyle) : baseStyle,
          ),
        ),
      ],
    );
  }
}
