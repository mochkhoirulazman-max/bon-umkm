import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/opname.dart';

class OpnameSummaryCard extends StatelessWidget {
  const OpnameSummaryCard({
    super.key,
    required this.saldoSistem,
    required this.totalFisik,
  });

  final int saldoSistem;
  final int totalFisik;

  @override
  Widget build(BuildContext context) {
    final selisih = totalFisik - saldoSistem;
    final isMatched = selisih == 0;
    final statusColor = isMatched
        ? BonColors.income
        : selisih > 0
        ? BonColors.bankQris
        : BonColors.expense;

    return BonCard(
      borderColor: statusColor.withValues(alpha: 0.45),
      color: statusColor.withValues(alpha: 0.08),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryCol(
                  label: 'Saldo Sistem',
                  value: CurrencyFormatter.formatRp(saldoSistem),
                ),
              ),
              Expanded(
                child: _SummaryCol(
                  label: 'Uang Fisik',
                  value: CurrencyFormatter.formatRp(totalFisik),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: <Widget>[
              Icon(
                isMatched ? Icons.verified_rounded : Icons.warning_amber_rounded,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isMatched
                      ? 'Cocok ✓ (0 Selisih)'
                      : selisih > 0
                      ? 'Lebih ${CurrencyFormatter.formatRp(selisih)}'
                      : 'Kurang ${CurrencyFormatter.formatRp(selisih.abs())}',
                  style: BonTheme.moneyStyle(
                    TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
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

class OpnameHistoryList extends StatelessWidget {
  const OpnameHistoryList({super.key, required this.history});

  final List<CashOpname> history;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 22),
        Text(
          'Riwayat Opname Terakhir',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        ...history.take(5).map((item) {
          final ok = item.selisih == 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: BonCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  Icon(
                    ok ? Icons.check_circle_outline : Icons.info_outline,
                    color: ok ? BonColors.income : BonColors.receivable,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          DateHelper.formatShortDate(item.tanggalLokal),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Fisik: ${CurrencyFormatter.formatRp(item.saldoFisik)} • '
                          'Sistem: ${CurrencyFormatter.formatRp(item.saldoSistem)}',
                          style: TextStyle(fontSize: 11, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    ok
                        ? 'Cocok'
                        : CurrencyFormatter.formatRp(
                            item.selisih,
                            showSign: true,
                          ),
                    style: BonTheme.moneyStyle(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: ok ? BonColors.income : BonColors.expense,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SummaryCol extends StatelessWidget {
  const _SummaryCol({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: BonColors.textSecondaryOf(context),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: BonTheme.moneyStyle(
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}
