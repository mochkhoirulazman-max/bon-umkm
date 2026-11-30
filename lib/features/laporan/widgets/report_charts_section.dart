import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/report_models.dart';

class ReportChartsSection extends StatelessWidget {
  const ReportChartsSection({
    super.key,
    required this.trendSeries,
    required this.expenseBreakdown,
    required this.hideBalance,
  });

  final List<TrendPoint> trendSeries;
  final List<CategoryBreakdownItem> expenseBreakdown;
  final bool hideBalance;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Column(
      children: <Widget>[
        BonCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    'Tren Masuk vs Keluar',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  const _LegendDot(color: BonColors.income, label: 'Masuk'),
                  const SizedBox(width: 10),
                  const _LegendDot(color: BonColors.expense, label: 'Keluar'),
                ],
              ),
              const SizedBox(height: 14),
              if (trendSeries.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'Belum ada data grafik pada periode ini.',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 185,
                  child: BarChart(_buildBarData(textSecondary)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BonCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Komposisi Pengeluaran Terbesar',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (expenseBreakdown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'Belum ada pengeluaran tercatat.',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                  ),
                )
              else
                _buildBreakdownRow(textSecondary),
            ],
          ),
        ),
      ],
    );
  }

  BarChartData _buildBarData(Color textSecondary) {
    final points = trendSeries.length > 12
        ? trendSeries.sublist(trendSeries.length - 12)
        : trendSeries;
    var maxY = 1000.0;
    for (final pt in points) {
      if (pt.masuk > maxY) maxY = pt.masuk.toDouble();
      if (pt.keluar > maxY) maxY = pt.keluar.toDouble();
    }

    return BarChartData(
      maxY: maxY * 1.18,
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) => FlLine(
          color: textSecondary.withValues(alpha: 0.14),
          strokeWidth: 1,
        ),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 26,
            getTitlesWidget: (value, meta) {
              final idx = value.toInt();
              if (idx < 0 || idx >= points.length) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  points[idx].label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
              );
            },
          ),
        ),
      ),
      barGroups: List<BarChartGroupData>.generate(points.length, (i) {
        final pt = points[i];
        return BarChartGroupData(
          x: i,
          barsSpace: 3,
          barRods: <BarChartRodData>[
            BarChartRodData(
              toY: pt.masuk.toDouble(),
              color: BonColors.income,
              width: 8,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
            BarChartRodData(
              toY: pt.keluar.toDouble(),
              color: BonColors.expense,
              width: 8,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(4),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildBreakdownRow(Color textSecondary) {
    final top = expenseBreakdown.take(5).toList();
    final totalAll = expenseBreakdown.fold<int>(0, (s, e) => s + e.total);

    return Row(
      children: <Widget>[
        SizedBox(
          width: 118,
          height: 118,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 28,
              sections: top.map((item) {
                final color = BonColors.parseHex(
                  item.colorHex,
                  fallback: BonColors.expense,
                );
                return PieChartSectionData(
                  value: item.total.toDouble(),
                  color: color,
                  radius: 24,
                  showTitle: false,
                );
              }).toList(),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            children: top.map((item) {
              final color = BonColors.parseHex(
                item.colorHex,
                fallback: BonColors.expense,
              );
              final pct = totalAll > 0 ? (item.total / totalAll) * 100 : 0.0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        item.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${pct.toStringAsFixed(0)}% • '
                      '${CurrencyFormatter.formatCompact(item.total, hide: hideBalance)}',
                      style: BonTheme.moneyStyle(
                        TextStyle(fontSize: 10.5, color: textSecondary),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: BonColors.textSecondaryOf(context),
          ),
        ),
      ],
    );
  }
}
