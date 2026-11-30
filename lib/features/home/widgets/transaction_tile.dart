import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/transaction.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.item,
    required this.hideBalance,
    required this.onTap,
  });

  final TransactionWithMeta item;
  final bool hideBalance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tx = item.tx;
    final textSecondary = BonColors.textSecondaryOf(context);
    final accent = _accentColor(tx.tipe);
    final title = _resolveTitle(item);
    final timeStr = DateHelper.formatTimeFromIso(tx.waktuTransaksi);

    final subtitleParts = <String>[
      if (tx.tipe == TransactionType.transfer && item.targetWalletName != null)
        '${item.walletName} -> ${item.targetWalletName}'
      else
        item.walletName,
      if (tx.biayaAdminMdr > 0)
        'MDR ${CurrencyFormatter.formatCompact(tx.biayaAdminMdr, hide: hideBalance)}',
      if (timeStr.isNotEmpty) timeStr,
    ];

    final amountText = CurrencyFormatter.formatRp(
      tx.nominalBersih,
      showSign: tx.tipe == TransactionType.masuk || tx.tipe == TransactionType.modal,
      hide: hideBalance,
    );
    final displayAmount = (tx.tipe == TransactionType.keluar ||
            tx.tipe == TransactionType.prive) &&
        !hideBalance
        ? '-$amountText'
        : amountText;

    return BonCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 16,
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_iconForType(tx.tipe), color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (tx.fotoNotaPath != null && tx.fotoNotaPath!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Icon(
                          Icons.photo_camera_back_outlined,
                          size: 15,
                          color: textSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitleParts.join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                displayAmount,
                style: BonTheme.moneyStyle(
                  TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              if (tx.catatan.isNotEmpty && item.categoryName != null)
                SizedBox(
                  width: 96,
                  child: Text(
                    tx.catatan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 11, color: textSecondary),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _resolveTitle(TransactionWithMeta item) {
    if (item.tx.tipe == TransactionType.transfer) {
      return item.tx.catatan.isNotEmpty
          ? item.tx.catatan
          : 'Pindah Saldo Dompet';
    }
    if (item.categoryName != null && item.categoryName!.isNotEmpty) {
      return item.categoryName!;
    }
    if (item.tx.catatan.isNotEmpty) return item.tx.catatan;
    return item.tx.tipe.label;
  }

  Color _accentColor(TransactionType tipe) {
    switch (tipe) {
      case TransactionType.masuk:
        return BonColors.income;
      case TransactionType.keluar:
        return BonColors.expense;
      case TransactionType.prive:
        return BonColors.prive;
      case TransactionType.modal:
        return BonColors.modal;
      case TransactionType.transfer:
        return BonColors.bankQris;
    }
  }

  IconData _iconForType(TransactionType tipe) {
    switch (tipe) {
      case TransactionType.masuk:
        return Icons.south_west_rounded;
      case TransactionType.keluar:
        return Icons.north_east_rounded;
      case TransactionType.prive:
        return Icons.person_outline_rounded;
      case TransactionType.modal:
        return Icons.savings_outlined;
      case TransactionType.transfer:
        return Icons.swap_horiz_rounded;
    }
  }
}
