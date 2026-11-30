import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../core/widgets/spotlight_guide.dart';
import '../../data/models/business.dart';
import '../../data/models/opname.dart';
import '../../data/models/transaction.dart';
import '../../data/models/wallet.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../usaha/wallet_management_screen.dart';
import '../usaha/wallet_transfer_sheet.dart';
import 'quick_entry_sheet.dart';
import 'recurring_rules_screen.dart';
import 'transaction_detail_sheet.dart';
import 'widgets/hero_balance_card.dart';
import 'widgets/home_action_widgets.dart';
import 'widgets/transaction_tile.dart';
import 'widgets/wallet_strip.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.isActiveTab = false,
    this.tourTrigger,
  });

  final bool isActiveTab;
  final ValueNotifier<int>? tourTrigger;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  static const String _tourKey = 'home';
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _heroKey = GlobalKey();
  final GlobalKey _quickButtonsKey = GlobalKey();
  final GlobalKey _walletsKey = GlobalKey();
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
  void didUpdateWidget(covariant HomeScreen oldWidget) {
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
    _searchController.dispose();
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
          targetKey: _heroKey,
          title: 'Total Kas & Laba Real-Time',
          description:
              'Pantau saldo gabungan seluruh dompet serta pemasukan, pengeluaran, dan laba periode pilihan Anda.',
        ),
        SpotlightStep(
          targetKey: _quickButtonsKey,
          title: 'Catat Kas Kurang dari 4 Detik',
          description:
              'Ketuk Uang Masuk atau Uang Keluar untuk mencatat dengan kalkulator bawaan dan foto nota.',
        ),
        SpotlightStep(
          targetKey: _walletsKey,
          title: 'Kartu Saldo Multi-Dompet',
          description:
              'Cek sisa Tunai Laci, Rekening Bank, dan QRIS secara terpisah agar uang usaha rapi.',
        ),
      ],
      onCompleted: () => settings.markTourSeen(_tourKey),
      onSkipAll: () => settings.markAllToursSeen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final hideBalance = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hideBalance,
    );
    final categories = context.select<BusinessProvider, List<CategoryModel>>(
      (p) => p.categories,
    );
    final totalKas = context.select<CashbookProvider, int>((p) => p.totalKas);
    final summary = context.select<CashbookProvider, PeriodSummary>(
      (p) => p.summary,
    );
    final periodFilter = context.select<CashbookProvider, PeriodFilter>(
      (p) => p.periodFilter,
    );
    final wallets = context.select<CashbookProvider, List<WalletWithBalance>>(
      (p) => p.wallets,
    );
    final transactions =
        context.select<CashbookProvider, List<TransactionWithMeta>>(
      (p) => p.transactions,
    );
    final dueRules = context.select<CashbookProvider, List<RecurringRule>>(
      (p) => p.dueRecurringRules,
    );
    final selectedCategoryId = context.select<CashbookProvider, String?>(
      (p) => p.selectedCategoryId,
    );

    final groupedRows = _buildGroupedRows(transactions);
    final textSecondary = BonColors.textSecondaryOf(context);

    return RefreshIndicator(
      onRefresh: () async {
        final bizId = context.read<BusinessProvider>().activeBusiness?.id;
        if (bizId != null) {
          await context.read<CashbookProvider>().refreshAll(bizId);
        }
      },
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  HeroBalanceCard(
                    key: _heroKey,
                    totalKas: totalKas,
                    summary: summary,
                    activeFilter: periodFilter,
                    hideBalance: hideBalance,
                    onSelectFilter: (f) {
                      context.read<CashbookProvider>().setPeriodFilter(f);
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    key: _quickButtonsKey,
                    children: <Widget>[
                      Expanded(
                        child: BigCashButton(
                          label: 'Uang Masuk',
                          icon: Icons.add_rounded,
                          color: BonColors.income,
                          onTap: () => QuickEntrySheet.show(
                            context,
                            initialType: TransactionType.masuk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BigCashButton(
                          label: 'Uang Keluar',
                          icon: Icons.remove_rounded,
                          color: BonColors.expense,
                          onTap: () => QuickEntrySheet.show(
                            context,
                            initialType: TransactionType.keluar,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  WalletStrip(
                    key: _walletsKey,
                    wallets: wallets,
                    hideBalance: hideBalance,
                    onWalletTap: (_) => WalletTransferSheet.show(context),
                    onManageWallets: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WalletManagementScreen(),
                        ),
                      );
                    },
                  ),
                  if (dueRules.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    DueRecurringBanner(
                      rule: dueRules.first,
                      dueCount: dueRules.length,
                      onExecute: () {
                        context
                            .read<CashbookProvider>()
                            .executeRecurringRule(dueRules.first.id);
                      },
                      onViewAll: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RecurringRulesScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Text(
                        'Transaksi Terkini',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Text(
                        '${transactions.length} catatan',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      context.read<CashbookProvider>().setSearchQuery(val);
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari catatan, kategori, atau dompet...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                context
                                    .read<CashbookProvider>()
                                    .setSearchQuery('');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null,
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 34,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: const Text('Semua'),
                            selected: selectedCategoryId == null,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              context
                                  .read<CashbookProvider>()
                                  .setCategoryFilter(null);
                            },
                          ),
                        ),
                        ...categories.map((cat) {
                          final selected = cat.id == selectedCategoryId;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(cat.nama),
                              selected: selected,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) {
                                context
                                    .read<CashbookProvider>()
                                    .setCategoryFilter(
                                      selected ? null : cat.id,
                                    );
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          if (groupedRows.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
              sliver: SliverToBoxAdapter(
                child: BonCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 42,
                        color: textSecondary.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Belum ada transaksi pada periode ini',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ketuk + Uang Masuk atau - Uang Keluar untuk mencatat.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final row = groupedRows[index];
                    if (row.dateHeader != null) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 6),
                        child: Text(
                          DateHelper.formatFullDate(row.dateHeader!),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textSecondary,
                          ),
                        ),
                      );
                    }
                    final txItem = row.item!;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TransactionTile(
                        item: txItem,
                        hideBalance: hideBalance,
                        onTap: () => TransactionDetailSheet.show(
                          context,
                          txItem,
                        ),
                      ),
                    );
                  },
                  childCount: groupedRows.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<_TxListRow> _buildGroupedRows(List<TransactionWithMeta> list) {
    final rows = <_TxListRow>[];
    String? lastDate;
    for (final item in list) {
      if (item.tx.tanggalLokal != lastDate) {
        lastDate = item.tx.tanggalLokal;
        rows.add(_TxListRow.header(lastDate));
      }
      rows.add(_TxListRow.item(item));
    }
    return rows;
  }
}

class _TxListRow {
  const _TxListRow.header(this.dateHeader) : item = null;
  const _TxListRow.item(this.item) : dateHeader = null;

  final String? dateHeader;
  final TransactionWithMeta? item;
}
