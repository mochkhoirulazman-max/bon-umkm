import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/report_models.dart';

class ReportInsightsCard extends StatelessWidget {
  const ReportInsightsCard({
    super.key,
    required this.insights,
    required this.hideBalance,
    required this.onEditMonthlyTarget,
  });

  final ReportInsights insights;
  final bool hideBalance;
  final ValueChanged<int> onEditMonthlyTarget;

  Future<void> _showTargetDialog(BuildContext context) async {
    final ctrl = TextEditingController(
      text: insights.targetOmzetBulanan > 0
          ? insights.targetOmzetBulanan.toString()
          : '',
    );
    final saved = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Target Omzet Bulanan'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: const InputDecoration(
            labelText: 'Target Omzet',
            prefixText: 'Rp ',
            hintText: 'Misal: 15000000',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = int.tryParse(ctrl.text.trim()) ?? 0;
              Navigator.pop<int>(ctx, val);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (saved != null) {
      onEditMonthlyTarget(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final vsPct = insights.vsYesterdayPercent;

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: BonCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Hari Paling Ramai',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      insights.hariTeramaiLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatRp(
                        insights.hariTeramaiOmzet,
                        hide: hideBalance,
                      ),
                      style: BonTheme.moneyStyle(
                        const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: BonColors.emeraldStart,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BonCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vsPct != null
                          ? 'Vs Kemarin'
                          : 'Rata-Rata Omzet Harian',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                    const SizedBox(height: 4),
                    if (vsPct != null)
                      Text(
                        '${vsPct >= 0 ? '+' : ''}${vsPct.toStringAsFixed(1)}%',
                        style: BonTheme.moneyStyle(
                          TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: vsPct >= 0
                                ? BonColors.income
                                : BonColors.expense,
                          ),
                        ),
                      )
                    else
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.formatRp(
                            insights.rataRataOmzetHarian,
                            hide: hideBalance,
                          ),
                          style: BonTheme.moneyStyle(
                            const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    Text(
                      vsPct != null
                          ? 'Perbandingan harian'
                          : 'Per hari aktif',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        BonCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.flag_outlined,
                    size: 18,
                    color: BonColors.emeraldStart,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Target Omzet Bulan Ini',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showTargetDialog(context),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Atur Target'),
                  ),
                ],
              ),
              if (insights.targetOmzetBulanan <= 0)
                Text(
                  'Belum diatur. Ketuk Atur Target untuk memantau pencapaian bulanan.',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                )
              else ...<Widget>[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: insights.targetProgress,
                    minHeight: 8,
                    backgroundColor: textSecondary.withValues(alpha: 0.14),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      BonColors.emeraldStart,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      '${CurrencyFormatter.formatRp(insights.omzetBulanIni, hide: hideBalance)} '
                      '/ ${CurrencyFormatter.formatRp(insights.targetOmzetBulanan, hide: hideBalance)}',
                      style: BonTheme.moneyStyle(
                        TextStyle(fontSize: 11, color: textSecondary),
                      ),
                    ),
                    Text(
                      '${(insights.targetProgress * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: BonColors.emeraldStart,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (insights.topProducts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          BonCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Top 5 Produk Terlaris & Paling Untung',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                ...insights.topProducts.asMap().entries.map((e) {
                  final idx = e.key + 1;
                  final p = e.value;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 11,
                          backgroundColor:
                              BonColors.emeraldStart.withValues(alpha: 0.14),
                          child: Text(
                            '$idx',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: BonColors.emeraldStart,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${p.namaItem} (${p.totalQty} terjual)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'Laba ${CurrencyFormatter.formatCompact(p.totalProfit, hide: hideBalance)}',
                          style: BonTheme.moneyStyle(
                            const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: BonColors.income,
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
