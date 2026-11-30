import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../core/widgets/spotlight_guide.dart';
import '../../providers/product_receipt_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../home/recurring_rules_screen.dart';
import 'business/multi_business_sheet.dart';
import 'business/operator_profile_sheet.dart';
import 'cash_opname_screen.dart';
import 'printer/thermal_printer_screen.dart';
import 'product/hpp_calculator_screen.dart';
import 'product/product_catalog_screen.dart';
import 'receipt/receipt_builder_screen.dart';
import 'receipt/receipt_history_screen.dart';
import 'wallet_management_screen.dart';
import 'wallet_transfer_sheet.dart';

class UsahaHubScreen extends StatefulWidget {
  const UsahaHubScreen({
    super.key,
    this.isActiveTab = false,
    this.tourTrigger,
  });

  final bool isActiveTab;
  final ValueNotifier<int>? tourTrigger;

  @override
  State<UsahaHubScreen> createState() => _UsahaHubScreenState();
}

class _UsahaHubScreenState extends State<UsahaHubScreen>
    with AutomaticKeepAliveClientMixin {
  static const String _tourKey = 'usaha';
  final GlobalKey _gridTile0Key = GlobalKey();
  final GlobalKey _gridTileWalletKey = GlobalKey();
  bool _autoTourScheduled = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.tourTrigger?.addListener(_onManualTour);
    _scheduleAutoTourIfNeeded();
  }

  @override
  void didUpdateWidget(covariant UsahaHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tourTrigger != widget.tourTrigger) {
      oldWidget.tourTrigger?.removeListener(_onManualTour);
      widget.tourTrigger?.addListener(_onManualTour);
    }
    if (!oldWidget.isActiveTab && widget.isActiveTab) {
      _scheduleAutoTourIfNeeded();
    }
  }

  @override
  void dispose() {
    widget.tourTrigger?.removeListener(_onManualTour);
    super.dispose();
  }

  void _onManualTour() => _showTour();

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
          targetKey: _gridTile0Key,
          title: 'Pusat Alat Usaha UMKM',
          description:
              'Buat Nota Digital WA/PDF, kelola stok, hitung modal HPP, hingga atur Printer Thermal dari menu ini.',
        ),
        SpotlightStep(
          targetKey: _gridTileWalletKey,
          title: 'Multi-Dompet & Tutup Kas',
          description:
              'Pisahkan kas Laci Tunai, Bank, dan QRIS serta lakukan Cash Opname tutup warung dengan akurat.',
        ),
      ],
      onCompleted: () => settings.markTourSeen(_tourKey),
      onSkipAll: () => settings.markAllToursSeen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final textSecondary = BonColors.textSecondaryOf(context);
    final lowStockCount = context.select<ProductReceiptProvider, int>(
      (p) => p.lowStockCount,
    );
    final enableStock = context.select<SettingsLicenseProvider, bool>(
      (p) => p.enableStockModule,
    );
    final enableReceipt = context.select<SettingsLicenseProvider, bool>(
      (p) => p.enableReceiptModule,
    );
    final hasPro = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hasProAccess,
    );

    final tiles = <_BentoTile>[
      if (enableReceipt) ...< _BentoTile>[
        _BentoTile(
          key: _gridTile0Key,
          title: 'Buat Nota / BON',
          subtitle: 'Kirim WA, PDF & thermal',
          icon: Icons.receipt_long_rounded,
          color: BonColors.emeraldStart,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ReceiptBuilderScreen(),
            ),
          ),
        ),
        _BentoTile(
          title: 'Riwayat Nota',
          subtitle: 'Cek & void nota BON',
          icon: Icons.history_edu_rounded,
          color: BonColors.payable,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ReceiptHistoryScreen(),
            ),
          ),
        ),
      ],
      if (enableStock) ...<_BentoTile>[
        _BentoTile(
          title: 'Katalog & Stok',
          subtitle: lowStockCount > 0
              ? '$lowStockCount produk stok menipis'
              : 'Produk, barcode & restok',
          icon: Icons.inventory_2_rounded,
          color: lowStockCount > 0 ? BonColors.receivable : BonColors.prive,
          badgeText: lowStockCount > 0 ? '$lowStockCount TIPIS' : null,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ProductCatalogScreen(),
            ),
          ),
        ),
        _BentoTile(
          title: 'Kalkulator HPP',
          subtitle: 'Hitung modal & margin',
          icon: Icons.calculate_rounded,
          color: BonColors.modal,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const HppCalculatorScreen(),
            ),
          ),
        ),
      ],
      _BentoTile(
        key: enableReceipt ? _gridTileWalletKey : _gridTile0Key,
        title: 'Multi-Dompet',
        subtitle: 'Tunai, Bank & QRIS',
        icon: Icons.account_balance_wallet_rounded,
        color: BonColors.bankQris,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const WalletManagementScreen(),
          ),
        ),
      ),
      _BentoTile(
        title: 'Pindah Saldo',
        subtitle: 'Cairkan QRIS / transfer',
        icon: Icons.swap_horiz_rounded,
        color: BonColors.emeraldEnd,
        onTap: () => WalletTransferSheet.show(context),
      ),
      _BentoTile(
        title: 'Cash Opname Laci',
        subtitle: 'Hitung fisik tutup kas',
        icon: Icons.fact_check_rounded,
        color: BonColors.income,
        isProLocked: !hasPro,
        onTap: () {
          if (!ProGateHelper.requirePro(
            context,
            featureName: 'Cash Opname Laci Pecahan',
          )) {
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const CashOpnameScreen(),
            ),
          );
        },
      ),
      _BentoTile(
        title: 'Printer Thermal BT',
        subtitle: 'Struk Bluetooth 58 / 80mm',
        icon: Icons.print_rounded,
        color: BonColors.emeraldStart,
        isProLocked: !hasPro,
        onTap: () {
          if (!ProGateHelper.requirePro(
            context,
            featureName: 'Cetak Printer Thermal Bluetooth',
          )) {
            return;
          }
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ThermalPrinterScreen(),
            ),
          );
        },
      ),
      _BentoTile(
        title: 'Transaksi Rutin',
        subtitle: 'Sewa, listrik & cicilan',
        icon: Icons.event_repeat_rounded,
        color: BonColors.receivable,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const RecurringRulesScreen(),
          ),
        ),
      ),
      _BentoTile(
        title: 'Kelola Multi-Usaha',
        subtitle: 'Cabang & ringkasan total',
        icon: Icons.store_mall_directory_rounded,
        color: BonColors.emeraldStart,
        onTap: () => MultiBusinessSheet.show(context),
      ),
      _BentoTile(
        title: 'Profil Operator',
        subtitle: 'Ganti kasir / petugas aktif',
        icon: Icons.badge_outlined,
        color: BonColors.bankQris,
        onTap: () => OperatorProfileSheet.show(context),
      ),
    ];

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      itemCount: tiles.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.28,
      ),
      itemBuilder: (context, index) {
        final item = tiles[index];
        return KeyedSubtree(
          key: item.key,
          child: BonCard(
            onTap: item.onTap,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(item.icon, color: item.color, size: 22),
                    ),
                    const Spacer(),
                    if (item.badgeText != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: BonColors.receivable.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.badgeText!,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: BonColors.receivable,
                          ),
                        ),
                      )
                    else if (item.isProLocked)
                      const ProCrownMiniBadge(compact: true),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BentoTile {
  const _BentoTile({
    this.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.badgeText,
    this.isProLocked = false,
  });

  final GlobalKey? key;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? badgeText;
  final bool isProLocked;
}
