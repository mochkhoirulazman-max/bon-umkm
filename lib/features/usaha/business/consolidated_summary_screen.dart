import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/business.dart';
import '../../../data/models/report_models.dart';
import '../../../providers/report_provider.dart';
import '../../../providers/settings_license_provider.dart';

class ConsolidatedSummaryScreen extends StatefulWidget {
  const ConsolidatedSummaryScreen({super.key});

  @override
  State<ConsolidatedSummaryScreen> createState() =>
      _ConsolidatedSummaryScreenState();
}

class _ConsolidatedSummaryScreenState extends State<ConsolidatedSummaryScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      context.read<ReportProvider>().loadConsolidated();
    });
  }

  @override
  Widget build(BuildContext context) {
    final report = context.select<ReportProvider, ConsolidatedReport?>(
      (p) => p.consolidated,
    );
    final periodLabel = context.select<ReportProvider, String>(
      (p) => p.activePeriodLabel,
    );
    final hideBalance = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hideBalance,
    );
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan Gabungan Usaha')),
      body: report == null
          ? const Center(
              child: CircularProgressIndicator(color: BonColors.emeraldStart),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: BonColors.primaryGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Total Kas Gabungan (${report.items.length} Usaha)',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          CurrencyFormatter.formatRp(
                            report.totalKasSemua,
                            hide: hideBalance,
                          ),
                          style: BonTheme.moneyStyle(
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Periode: $periodLabel',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _MiniHeaderStat(
                              'Omzet Gabungan',
                              CurrencyFormatter.formatCompact(
                                report.totalOmzetSemua,
                                hide: hideBalance,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _MiniHeaderStat(
                              'Laba Gabungan',
                              CurrencyFormatter.formatCompact(
                                report.totalLabaSemua,
                                hide: hideBalance,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Performa per Cabang / Usaha',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                ...report.items.map((item) {
                  final jenisLabel =
                      BusinessType.fromCode(item.jenisUsaha).label;
                  final profitColor = item.labaBersih >= 0
                      ? BonColors.income
                      : BonColors.expense;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BonCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  item.nama,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                jenisLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              _BranchCol(
                                'Saldo Kas',
                                CurrencyFormatter.formatCompact(
                                  item.totalKas,
                                  hide: hideBalance,
                                ),
                              ),
                              _BranchCol(
                                'Omzet',
                                CurrencyFormatter.formatCompact(
                                  item.omzetBersih,
                                  hide: hideBalance,
                                ),
                              ),
                              _BranchCol(
                                'Laba Bersih',
                                CurrencyFormatter.formatCompact(
                                  item.labaBersih,
                                  hide: hideBalance,
                                ),
                                color: profitColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

class _MiniHeaderStat extends StatelessWidget {
  const _MiniHeaderStat(this.label, this.value);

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
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 11,
          ),
        ),
        Text(
          value,
          style: BonTheme.moneyStyle(
            const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _BranchCol extends StatelessWidget {
  const _BranchCol(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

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
        Text(
          value,
          style: BonTheme.moneyStyle(
            TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
