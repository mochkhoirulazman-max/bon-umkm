import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/report_models.dart';

class ProfitLossTab extends StatelessWidget {
  const ProfitLossTab({
    super.key,
    required this.report,
    required this.hideBalance,
  });

  final ProfitLossReport report;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final profitColor =
        report.labaBersih >= 0 ? BonColors.income : BonColors.expense;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BonCard(
          color: profitColor.withValues(alpha: 0.09),
          borderColor: profitColor.withValues(alpha: 0.3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Laba Bersih Usaha',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  CurrencyFormatter.formatRp(
                    report.labaBersih,
                    hide: hideBalance,
                  ),
                  style: BonTheme.moneyStyle(
                    TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: profitColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Prive, Suntik Modal & Transfer Dompet dikecualikan agar laba murni.',
                style: TextStyle(fontSize: 11, color: textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BonCard(
          child: Column(
            children: <Widget>[
              _LineRow(
                label: 'Omzet Bruto',
                amount: report.omzetBruto,
                hide: hideBalance,
              ),
              if (report.diskonNota > 0) ...<Widget>[
                const Divider(height: 14),
                _LineRow(
                  label: 'Info: Total Diskon Nota',
                  amount: report.diskonNota,
                  hide: hideBalance,
                  muted: true,
                ),
              ],
              const Divider(height: 14),
              _LineRow(
                label: 'Biaya MDR / Layanan',
                amount: -report.totalMdr,
                hide: hideBalance,
                color: BonColors.expense,
              ),
              const Divider(height: 14),
              _LineRow(
                label: 'Omzet Bersih',
                amount: report.omzetBersih,
                hide: hideBalance,
                bold: true,
              ),
              const Divider(height: 14),
              _LineRow(
                label: 'HPP / Belanja Modal Pokok',
                amount: -report.totalHpp,
                hide: hideBalance,
                color: BonColors.expense,
              ),
              const Divider(height: 14),
              _LineRow(
                label: 'Laba Kotor',
                amount: report.labaKotor,
                hide: hideBalance,
                bold: true,
              ),
              const Divider(height: 14),
              _LineRow(
                label: 'Total Beban Operasional',
                amount: -report.bebanOperasional,
                hide: hideBalance,
                color: BonColors.expense,
              ),
              const Divider(height: 14),
              _LineRow(
                label: 'Laba Bersih Usaha',
                amount: report.labaBersih,
                hide: hideBalance,
                bold: true,
                color: profitColor,
              ),
            ],
          ),
        ),
        if (report.expenseBreakdown.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          BonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Rincian Pengeluaran per Kategori',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...report.expenseBreakdown.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${item.nama} (${item.kelompok})',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          CurrencyFormatter.formatRp(
                            item.total,
                            hide: hideBalance,
                          ),
                          style: BonTheme.moneyStyle(
                            const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: BonColors.expense,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({
    required this.label,
    required this.amount,
    required this.hide,
    this.bold = false,
    this.muted = false,
    this.color,
  });

  final String label;
  final int amount;
  final bool hide;
  final bool bold;
  final bool muted;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: muted ? textSecondary : null,
            ),
          ),
        ),
        Text(
          CurrencyFormatter.formatRp(amount, hide: hide),
          style: BonTheme.moneyStyle(
            TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color ?? (muted ? textSecondary : null),
            ),
          ),
        ),
      ],
    );
  }
}
