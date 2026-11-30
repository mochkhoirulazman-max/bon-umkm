import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/bon_colors.dart';
import '../../../../core/theme/bon_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_helper.dart';
import '../../../../data/models/business.dart';
import '../../../../data/models/receipt.dart';

class ReceiptPrintableCard extends StatelessWidget {
  const ReceiptPrintableCard({
    super.key,
    required this.boundaryKey,
    required this.business,
    required this.data,
    required this.isPro,
  });

  final GlobalKey boundaryKey;
  final Business? business;
  final ReceiptWithItems data;
  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final r = data.receipt;
    final dateText = r.createdAt.length >= 10
        ? DateHelper.formatShortDate(r.createdAt.substring(0, 10))
        : r.createdAt;
    final statusColor = r.isVoid
        ? BonColors.expense
        : (r.statusBayar == ReceiptPaymentStatus.lunas
            ? BonColors.income
            : BonColors.receivable);

    return RepaintBoundary(
      key: boundaryKey,
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: BonColors.borderLight, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildBusinessLogo(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        business?.nama ?? 'Usaha Saya',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: BonColors.textPrimaryLight,
                        ),
                      ),
                      if (business != null && business!.alamat.isNotEmpty)
                        Text(
                          business!.alamat,
                          style: const TextStyle(
                            fontSize: 10,
                            color: BonColors.textSecondaryLight,
                          ),
                        ),
                      if (business != null && business!.noWa.isNotEmpty)
                        Text(
                          'WA: ${business!.noWa}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: BonColors.textSecondaryLight,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    r.isVoid ? 'VOID' : r.statusBayar.label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20, color: BonColors.borderLight),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  r.nomorBon,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: BonColors.textPrimaryLight,
                  ),
                ),
                Text(
                  dateText,
                  style: const TextStyle(
                    fontSize: 11,
                    color: BonColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              'Kepada: ${data.contactName ?? 'Pelanggan Umum'}',
              style: const TextStyle(
                fontSize: 11,
                color: BonColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              decoration: BoxDecoration(
                color: BonColors.canvasLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: <Widget>[
                  Expanded(
                    flex: 5,
                    child: Text(
                      'Item',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: BonColors.textSecondaryLight,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Qty',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: BonColors.textSecondaryLight,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'Total',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: BonColors.textSecondaryLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            ...data.items.map((it) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            it.namaItem,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: BonColors.textPrimaryLight,
                            ),
                          ),
                          Text(
                            '@ ${CurrencyFormatter.formatRp(it.hargaSatuan)}'
                            '${it.diskonItem > 0 ? ' (diskon ${CurrencyFormatter.formatRp(it.diskonItem)})' : ''}',
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: BonColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '${it.qty}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          color: BonColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        CurrencyFormatter.formatRp(it.lineTotal),
                        textAlign: TextAlign.right,
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: BonColors.textPrimaryLight,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(height: 16, color: BonColors.borderLight),
            _amountRow('Subtotal', r.subtotal),
            if (r.diskon > 0) _amountRow('Diskon Nota', -r.diskon),
            if (r.ongkir > 0) _amountRow('Ongkir', r.ongkir),
            if (r.pajak > 0) _amountRow('Pajak', r.pajak),
            const SizedBox(height: 4),
            _amountRow(
              'TOTAL',
              r.totalAkhir,
              bold: true,
              color: BonColors.emeraldStart,
            ),
            _amountRow('Dibayar', r.dibayar),
            if (r.sisaTagihan > 0)
              _amountRow(
                'Sisa Kasbon',
                r.sisaTagihan,
                bold: true,
                color: BonColors.receivable,
              ),
            if (r.footerNote.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Center(
                child: Text(
                  r.footerNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: BonColors.textPrimaryLight,
                  ),
                ),
              ),
            ],
            if (!isPro) ...<Widget>[
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Dibuat dengan Aplikasi BON',
                  style: TextStyle(
                    fontSize: 9.5,
                    color: BonColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessLogo() {
    final logoPath = business?.logoPath;
    if (isPro && logoPath != null && logoPath.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image(
          image: ResizeImage(FileImage(File(logoPath)), width: 160),
          width: 38,
          height: 38,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _defaultBadge(),
        ),
      );
    }
    return _defaultBadge();
  }

  Widget _defaultBadge() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        gradient: BonColors.primaryGradient,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(
        Icons.receipt_long_rounded,
        color: Colors.white,
        size: 18,
      ),
    );
  }

  Widget _amountRow(
    String label,
    int amount, {
    bool bold = false,
    Color color = BonColors.textPrimaryLight,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 12 : 11,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: BonColors.textPrimaryLight,
            ),
          ),
          Text(
            CurrencyFormatter.formatRp(amount),
            style: BonTheme.moneyStyle(
              TextStyle(
                fontSize: bold ? 13 : 11,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
