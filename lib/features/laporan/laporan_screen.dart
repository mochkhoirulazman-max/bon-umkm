import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../data/models/business.dart';
import '../../data/models/report_models.dart';
import '../../providers/business_provider.dart';
import '../../providers/report_provider.dart';
import '../../providers/settings_license_provider.dart';
import 'widgets/balance_sheet_tab.dart';
import 'widgets/cashflow_tab.dart';
import 'widgets/period_selector_bar.dart';
import 'widgets/profit_loss_tab.dart';
import 'widgets/report_charts_section.dart';
import 'widgets/report_insights_card.dart';
import 'widgets/tax_kur_tab.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen>
    with AutomaticKeepAliveClientMixin {
  static const List<String> _subTabs = <String>[
    'Ringkasan',
    'Laba Rugi',
    'Arus Kas',
    'Neraca',
    'Pajak & KUR',
  ];

  int _subTabIndex = 0;

  @override
  bool get wantKeepAlive => true;

  Future<void> _pickDateOrRange(Business? biz, ReportPeriodMode mode) async {
    if (biz == null) return;
    final provider = context.read<ReportProvider>();
    if (mode == ReportPeriodMode.harian) {
      final picked = await showDatePicker(
        context: context,
        initialDate: provider.anchorDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
      );
      if (picked != null && mounted) {
        await provider.setDailyDate(picked, biz);
      }
      return;
    }

    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: provider.customRange,
    );
    if (range != null && mounted) {
      await provider.setCustomRange(range, biz);
    }
  }

  Future<void> _exportPdf(Business? biz) async {
    if (biz == null) return;
    try {
      await context.read<ReportProvider>().exportPeriodPdf(biz);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal ekspor PDF: $e')),
      );
    }
  }

  Future<void> _exportExcel(Business? biz) async {
    if (biz == null) return;
    try {
      await context.read<ReportProvider>().exportExcel(biz);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal ekspor Excel: $e')),
      );
    }
  }

  Future<void> _exportKurPdf(Business? biz, int months) async {
    if (biz == null) return;
    try {
      await context.read<ReportProvider>().exportKurPdf(biz, months: months);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat PDF KUR: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final biz = context.select<BusinessProvider, Business?>(
      (p) => p.activeBusiness,
    );
    final hideBalance = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hideBalance,
    );
    final mode = context.select<ReportProvider, ReportPeriodMode>((p) => p.mode);
    final periodLabel = context.select<ReportProvider, String>(
      (p) => p.activePeriodLabel,
    );
    final snapshot = context.select<ReportProvider, FullReportSnapshot?>(
      (p) => p.snapshot,
    );
    final isLoading = context.select<ReportProvider, bool>((p) => p.isLoading);
    final isExporting = context.select<ReportProvider, bool>(
      (p) => p.isExporting,
    );
    final textSecondary = BonColors.textSecondaryOf(context);

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isExporting ? null : () => _exportPdf(biz),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                  label: const Text('Ekspor PDF Resmi'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isExporting ? null : () => _exportExcel(biz),
                  icon: const Icon(Icons.table_chart_outlined, size: 17),
                  label: const Text('Ekspor Excel'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              if (biz != null) {
                await context.read<ReportProvider>().refreshAll(biz);
              }
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 115),
              children: <Widget>[
                PeriodSelectorBar(
                  mode: mode,
                  periodLabel: periodLabel,
                  onSelectMode: (m) {
                    if (biz != null) {
                      context.read<ReportProvider>().setMode(m, biz);
                    }
                  },
                  onShift: (delta) {
                    if (biz != null) {
                      context.read<ReportProvider>().shiftPeriod(delta, biz);
                    }
                  },
                  onPickDateOrRange: () => _pickDateOrRange(biz, mode),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _subTabs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final selected = _subTabIndex == index;
                      return ChoiceChip(
                        label: Text(_subTabs[index]),
                        selected: selected,
                        visualDensity: VisualDensity.compact,
                        selectedColor:
                            BonColors.emeraldStart.withValues(alpha: 0.16),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? BonColors.emeraldStart
                              : textSecondary,
                        ),
                        onSelected: (_) => setState(() => _subTabIndex = index),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                if (isLoading || snapshot == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: BonColors.emeraldStart,
                      ),
                    ),
                  )
                else
                  _buildTabBody(biz, snapshot, hideBalance, isExporting),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabBody(
    Business? biz,
    FullReportSnapshot snapshot,
    bool hideBalance,
    bool isExporting,
  ) {
    switch (_subTabIndex) {
      case 0:
        return Column(
          children: <Widget>[
            ReportChartsSection(
              trendSeries: snapshot.trendSeries,
              expenseBreakdown: snapshot.profitLoss.expenseBreakdown,
              hideBalance: hideBalance,
            ),
            const SizedBox(height: 12),
            ReportInsightsCard(
              insights: snapshot.insights,
              hideBalance: hideBalance,
              onEditMonthlyTarget: (target) {
                if (biz != null) {
                  context.read<BusinessProvider>().updateActiveBusinessProfile(
                    biz.copyWith(targetOmzetBulanan: target),
                  );
                }
              },
            ),
          ],
        );
      case 1:
        return ProfitLossTab(
          report: snapshot.profitLoss,
          hideBalance: hideBalance,
        );
      case 2:
        return CashflowTab(
          report: snapshot.cashflow,
          hideBalance: hideBalance,
        );
      case 3:
        return BalanceSheetTab(
          report: snapshot.balanceSheet,
          hideBalance: hideBalance,
        );
      case 4:
      default:
        return TaxKurTab(
          report: snapshot.taxReport,
          hideBalance: hideBalance,
          isExporting: isExporting,
          onEditTaxRate: (rate) {
            if (biz != null) {
              context.read<BusinessProvider>().updateActiveBusinessProfile(
                biz.copyWith(tarifPajakPersen: rate),
              );
            }
          },
          onExportKurPdf: (months) => _exportKurPdf(biz, months),
        );
    }
  }
}
