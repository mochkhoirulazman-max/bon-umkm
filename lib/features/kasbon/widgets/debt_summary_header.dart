import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/debt.dart';

class DebtSummaryHeader extends StatelessWidget {
  const DebtSummaryHeader({
    super.key,
    required this.summary,
    required this.periodOmzetBersih,
    required this.hideBalance,
  });

  final DebtSummary summary;
  final int periodOmzetBersih;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final totalPerforma = periodOmzetBersih + summary.totalPiutangAktif;

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: BonCard(
                padding: const EdgeInsets.all(14),
                borderColor: BonColors.receivable.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.south_west_rounded,
                          size: 16,
                          color: BonColors.receivable,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Piutang (${summary.countPiutangAktif})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.formatRp(
                          summary.totalPiutangAktif,
                          hide: hideBalance,
                        ),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: BonColors.receivable,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      'Pelanggan ngutang',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BonCard(
                padding: const EdgeInsets.all(14),
                borderColor: BonColors.payable.withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.north_east_rounded,
                          size: 16,
                          color: BonColors.payable,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Utang Saya (${summary.countUtangAktif})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyFormatter.formatRp(
                          summary.totalUtangAktif,
                          hide: hideBalance,
                        ),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: BonColors.payable,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      'Ke supplier / modal',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        BonCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.insights_rounded,
                size: 18,
                color: BonColors.emeraldStart,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Performa (Cash Basis + Piutang Berjalan)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.formatRp(totalPerforma, hide: hideBalance),
                style: BonTheme.moneyStyle(
                  const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: BonColors.emeraldStart,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
