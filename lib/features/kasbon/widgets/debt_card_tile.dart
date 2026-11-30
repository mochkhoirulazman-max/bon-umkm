import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/debt.dart';

class DebtCardTile extends StatelessWidget {
  const DebtCardTile({
    super.key,
    required this.item,
    required this.todayYmd,
    required this.hideBalance,
    required this.onTap,
    required this.onPayTap,
    required this.onWaTap,
  });

  final DebtWithContact item;
  final String todayYmd;
  final bool hideBalance;
  final VoidCallback onTap;
  final VoidCallback onPayTap;
  final VoidCallback onWaTap;

  @override
  Widget build(BuildContext context) {
    final debt = item.debt;
    final textSecondary = BonColors.textSecondaryOf(context);
    final urgency = debt.urgencyForDate(todayYmd);
    final badgeColor = _urgencyColor(urgency);
    final isPaid = debt.status == DebtStatus.lunas;
    final progress = debt.nominalPokok > 0
        ? (debt.nominalTerbayar / debt.nominalPokok).clamp(0.0, 1.0)
        : 0.0;

    return BonCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.contactName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      debt.tanggalJatuhTempo != null &&
                              debt.tanggalJatuhTempo!.isNotEmpty
                          ? 'Jatuh tempo: ${DateHelper.formatShortDate(debt.tanggalJatuhTempo!)}'
                          : 'Mulai: ${DateHelper.formatShortDate(debt.tanggalMulai)}',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  urgency.label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      isPaid ? 'Total Lunas' : 'Sisa Kasbon',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                    Text(
                      CurrencyFormatter.formatRp(
                        isPaid ? debt.nominalPokok : debt.sisaKasbon,
                        hide: hideBalance,
                      ),
                      style: BonTheme.moneyStyle(
                        TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isPaid
                              ? BonColors.income
                              : (debt.jenis == DebtType.piutang
                                  ? BonColors.receivable
                                  : BonColors.payable),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isPaid) ...<Widget>[
                OutlinedButton.icon(
                  onPressed: onWaTap,
                  icon: const Icon(Icons.chat_outlined, size: 16),
                  label: const Text('WA'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: onPayTap,
                  style: ElevatedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  child: const Text('Bayar'),
                ),
              ],
            ],
          ),
          if (!isPaid && debt.nominalTerbayar > 0) ...<Widget>[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                backgroundColor: textSecondary.withValues(alpha: 0.15),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  BonColors.income,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Terbayar ${CurrencyFormatter.formatRp(debt.nominalTerbayar, hide: hideBalance)} '
              'dari ${CurrencyFormatter.formatRp(debt.nominalPokok, hide: hideBalance)}',
              style: TextStyle(fontSize: 11, color: textSecondary),
            ),
          ],
          if (debt.catatan.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              debt.catatan,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  Color _urgencyColor(DueUrgency urgency) {
    switch (urgency) {
      case DueUrgency.lewatTempo:
        return BonColors.expense;
      case DueUrgency.hariIni:
        return BonColors.receivable;
      case DueUrgency.aman:
      case DueUrgency.lunas:
        return BonColors.income;
      case DueUrgency.tanpaTempo:
        return BonColors.bankQris;
    }
  }
}
