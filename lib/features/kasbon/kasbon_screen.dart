import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../core/widgets/spotlight_guide.dart';
import '../../data/models/debt.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/debt_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../../services/whatsapp_service.dart';
import 'contact_manager_sheet.dart';
import 'debt_detail_sheet.dart';
import 'debt_form_sheet.dart';
import 'debt_payment_sheet.dart';
import 'widgets/debt_card_tile.dart';
import 'widgets/debt_summary_header.dart';

class KasbonScreen extends StatefulWidget {
  const KasbonScreen({
    super.key,
    this.isActiveTab = false,
    this.tourTrigger,
  });

  final bool isActiveTab;
  final ValueNotifier<int>? tourTrigger;

  @override
  State<KasbonScreen> createState() => _KasbonScreenState();
}

class _KasbonScreenState extends State<KasbonScreen>
    with AutomaticKeepAliveClientMixin {
  static const String _tourKey = 'kasbon';
  final TextEditingController _searchCtrl = TextEditingController();
  final GlobalKey _summaryKey = GlobalKey();
  final GlobalKey _addKasbonKey = GlobalKey();
  final GlobalKey _priorityKey = GlobalKey();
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
  void didUpdateWidget(covariant KasbonScreen oldWidget) {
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
    _searchCtrl.dispose();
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
          targetKey: _summaryKey,
          title: 'Pantau Piutang & Utang',
          description:
              'Lihat total tagihan pelanggan yang belum dibayar dan utang ke supplier dalam satu layar.',
        ),
        SpotlightStep(
          targetKey: _addKasbonKey,
          title: 'Catat Kasbon & Cicilan',
          description:
              'Tambahkan kasbon baru atau terima cicilan yang otomatis masuk ke saldo dompet Anda.',
        ),
        SpotlightStep(
          targetKey: _priorityKey,
          title: 'Radar Jatuh Tempo & WA 1-Klik',
          description:
              'Saring kasbon yang mendekati atau lewat jatuh tempo lalu kirim pengingat sopan ke WhatsApp.',
        ),
      ],
      onCompleted: () => settings.markTourSeen(_tourKey),
      onSkipAll: () => settings.markAllToursSeen(),
    );
  }

  Future<void> _sendQuickWa(DebtWithContact item) async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Kirim WA Tagihan 1-Klik',
      reason:
          'Di mode Gratis Anda bisa menyalin teks tagihan dari detail kasbon. Kirim WA 1-Klik adalah fitur BON PRO.',
    )) {
      return;
    }
    final debtProvider = context.read<DebtProvider>();
    final bizName =
        context.read<BusinessProvider>().activeBusiness?.nama ?? 'Usaha Saya';
    final payments = await debtProvider.getDebtPayments(item.debt.id);
    final msg = WhatsAppService.buildKasbonReminderText(
      item: item,
      payments: payments,
      businessName: bizName,
    );
    final opened = await WhatsAppService.openWhatsAppChat(
      phone: item.contactWa,
      message: msg,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final hideBalance = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hideBalance,
    );
    final omzetBersih = context.select<CashbookProvider, int>(
      (p) => p.summary.omzetBersih,
    );
    final summary = context.select<DebtProvider, DebtSummary>(
      (p) => p.summary,
    );
    final debts = context.select<DebtProvider, List<DebtWithContact>>(
      (p) => p.debts,
    );
    final activeTab = context.select<DebtProvider, KasbonTab>(
      (p) => p.activeTab,
    );
    final onlyDue = context.select<DebtProvider, bool>(
      (p) => p.onlyDueFilter,
    );

    final todayYmd = DateHelper.toLocalDateKey(DateTime.now());
    final textSecondary = BonColors.textSecondaryOf(context);

    return RefreshIndicator(
      onRefresh: () async {
        final bizId = context.read<BusinessProvider>().activeBusiness?.id;
        if (bizId != null) {
          await context.read<DebtProvider>().refreshAll(bizId);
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
                  DebtSummaryHeader(
                    key: _summaryKey,
                    summary: summary,
                    periodOmzetBersih: omzetBersih,
                    hideBalance: hideBalance,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ElevatedButton.icon(
                          key: _addKasbonKey,
                          onPressed: () => DebtFormSheet.show(
                            context,
                            initialType: activeTab == KasbonTab.utang
                                ? DebtType.utang
                                : DebtType.piutang,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Catat Kasbon'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => ContactManagerSheet.show(context),
                        icon: const Icon(Icons.people_outline_rounded, size: 18),
                        label: const Text('Kontak'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      _TabPill(
                        label: 'Pelanggan Ngutang',
                        selected: activeTab == KasbonTab.piutang,
                        onTap: () => context
                            .read<DebtProvider>()
                            .setTab(KasbonTab.piutang),
                      ),
                      const SizedBox(width: 6),
                      _TabPill(
                        label: 'Utang Supplier',
                        selected: activeTab == KasbonTab.utang,
                        onTap: () => context
                            .read<DebtProvider>()
                            .setTab(KasbonTab.utang),
                      ),
                      const SizedBox(width: 6),
                      _TabPill(
                        label: 'Lunas',
                        selected: activeTab == KasbonTab.lunas,
                        onTap: () => context
                            .read<DebtProvider>()
                            .setTab(KasbonTab.lunas),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) {
                            context.read<DebtProvider>().setSearchQuery(v);
                          },
                          decoration: InputDecoration(
                            hintText: 'Cari nama atau barang...',
                            prefixIcon:
                                const Icon(Icons.search_rounded, size: 19),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      context
                                          .read<DebtProvider>()
                                          .setSearchQuery('');
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  )
                                : null,
                            isDense: true,
                          ),
                        ),
                      ),
                      if (activeTab != KasbonTab.lunas) ...<Widget>[
                        const SizedBox(width: 8),
                        FilterChip(
                          key: _priorityKey,
                          label: Text(
                            'Prioritas (${summary.countJatuhTempo})',
                          ),
                          selected: onlyDue,
                          selectedColor:
                              BonColors.expense.withValues(alpha: 0.16),
                          onSelected: (v) {
                            context.read<DebtProvider>().setOnlyDueFilter(v);
                          },
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          if (debts.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
              sliver: SliverToBoxAdapter(
                child: BonCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        Icons.menu_book_outlined,
                        size: 40,
                        color: textSecondary.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Tidak ada catatan kasbon di tab ini',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ketuk Catat Kasbon atau buat Nota berstatus DP/Kasbon.',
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
                    final item = debts[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: DebtCardTile(
                        item: item,
                        todayYmd: todayYmd,
                        hideBalance: hideBalance,
                        onTap: () => DebtDetailSheet.show(context, item),
                        onPayTap: () => DebtPaymentSheet.show(context, item),
                        onWaTap: () => _sendQuickWa(item),
                      ),
                    );
                  },
                  childCount: debts.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? BonColors.emeraldStart.withValues(alpha: 0.14)
                : BonColors.cardOf(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? BonColors.emeraldStart
                  : BonColors.borderOf(context),
            ),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: selected ? BonColors.emeraldStart : textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
