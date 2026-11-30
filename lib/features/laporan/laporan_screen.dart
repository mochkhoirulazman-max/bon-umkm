import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/spotlight_guide.dart';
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
  const LaporanScreen({
    super.key,
    this.isActiveTab = false,
    this.tourTrigger,
  });

  final bool isActiveTab;
  final ValueNotifier<int>? tourTrigger;

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen>
    with AutomaticKeepAliveClientMixin {
  static const String _tourKey = 'laporan';
  static const List<String> _baseSubTabs = <String>[
    'Ringkasan',
    'Laba Rugi',
    'Arus Kas',
    'Neraca',
  ];

  final GlobalKey _exportRowKey = GlobalKey();
  final GlobalKey _periodKey = GlobalKey();
  final GlobalKey _subTabsKey = GlobalKey();
  int _subTabIndex = 0;
  bool _autoTourScheduled = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.tourTrigger?.addListener(_showTour);
    _scheduleAutoTourIfNeeded();
  }

  @override
  void didUpdateWidget(covariant LaporanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tourTrigger != widget.tourTrigger) {
      oldWidget.tourTrigger?.removeListener(_showTour);
      widget.tourTrigger?.addListener(_showTour);
    }
    if (!oldWidget.isActiveTab && widget.isActiveTab) {
      _scheduleAutoTourIfNeeded();
    }
  }

  @override
  void dispose() {
    widget.tourTrigger?.removeListener(_showTour);
    super.dispose();
  }

  void _scheduleAutoTourIfNeeded() {
    if (!widget.isActiveTab || _autoTourScheduled) return;
    _autoTourScheduled = true;
    Future<void>.delayed(const Duration(milliseconds: 380), () {
      if (!mounted || !widget.isActiveTab) return;
      final settings = context.read<SettingsLicenseProvider>();
      if (!settings.hasSeenTour(_tourKey)) {
        _showTour();
      } else {
        _autoTourScheduled = false;
      }
    });
  }

  void _showTour() {
    final settings = context.read<SettingsLicenseProvider>();
    SpotlightGuide.show(
      context,
      steps: <SpotlightStep>[
        SpotlightStep(
          targetKey: _periodKey,
          title: 'Pilih Rentang Waktu Fleksibel',
          description:
              'Tampilkan laporan Harian, Mingguan, Bulanan, Tahunan, Sepanjang Waktu, atau Rentang Kustom.',
        ),
        SpotlightStep(
          targetKey: _exportRowKey,
          title: 'Ekspor PDF Resmi & Excel (.xlsx)',
          description:
              'Unduh laporan keuangan siap cetak atau spreadsheet Excel multi-sheet untuk pembukuan rapi.',
        ),
        SpotlightStep(
          targetKey: _subTabsKey,
          title: 'Laba Rugi, Neraca & Pajak KUR',
          description:
              'Beralih antar laporan akuntansi atau pantau bebas pajak UMKM Rp 500 jt dan cetak paket pengajuan KUR.',
        ),
      ],
      onCompleted: () => settings.markTourSeen(_tourKey),
      onSkipAll: () => settings.markAllToursSeen(),
    );
  }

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
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Ekspor PDF Resmi',
    )) {
      return;
    }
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
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Ekspor Excel (.xlsx) Multi-Sheet',
    )) {
      return;
    }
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
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Paket PDF Siap KUR',
    )) {
      return;
    }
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
    final enableTaxKur = context.select<SettingsLicenseProvider, bool>(
      (p) => p.enableTaxKurModule,
    );
    final hasPro = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hasProAccess,
    );
    final subTabs = <String>[
      ..._baseSubTabs,
      if (enableTaxKur) 'Pajak & KUR',
    ];
    final safeTabIndex = _subTabIndex.clamp(0, subTabs.length - 1);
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
          key: _exportRowKey,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isExporting ? null : () => _exportPdf(biz),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Ekspor PDF Resmi'),
                      if (!hasPro) ...<Widget>[
                        const SizedBox(width: 4),
                        const ProCrownMiniBadge(compact: true),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isExporting ? null : () => _exportExcel(biz),
                  icon: const Icon(Icons.table_chart_outlined, size: 17),
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Ekspor Excel'),
                      if (!hasPro) ...<Widget>[
                        const SizedBox(width: 4),
                        const ProCrownMiniBadge(compact: true),
                      ],
                    ],
                  ),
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
                  key: _periodKey,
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
                  key: _subTabsKey,
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: subTabs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final selected = safeTabIndex == index;
                      final proLocked = !hasPro && index >= 3;
                      return ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(subTabs[index]),
                            if (proLocked) ...<Widget>[
                              const SizedBox(width: 4),
                              const ProCrownMiniBadge(compact: true),
                            ],
                          ],
                        ),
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
                        onSelected: (_) {
                          if (index >= 3 &&
                              !ProGateHelper.requirePro(
                                context,
                                featureName: subTabs[index],
                              )) {
                            return;
                          }
                          setState(() => _subTabIndex = index);
                        },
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
                  _buildTabBody(
                    biz,
                    snapshot,
                    hideBalance,
                    isExporting,
                    safeTabIndex,
                  ),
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
    int tabIndex,
  ) {
    switch (tabIndex) {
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
