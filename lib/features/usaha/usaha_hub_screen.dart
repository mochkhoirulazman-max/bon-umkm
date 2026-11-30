import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';
import '../../providers/product_receipt_provider.dart';
import '../home/recurring_rules_screen.dart';
import 'business/multi_business_sheet.dart';
import 'business/operator_profile_sheet.dart';
import 'cash_opname_screen.dart';
import 'product/hpp_calculator_screen.dart';
import 'product/product_catalog_screen.dart';
import 'receipt/receipt_builder_screen.dart';
import 'receipt/receipt_history_screen.dart';
import 'wallet_management_screen.dart';
import 'wallet_transfer_sheet.dart';

class UsahaHubScreen extends StatefulWidget {
  const UsahaHubScreen({super.key});

  @override
  State<UsahaHubScreen> createState() => _UsahaHubScreenState();
}

class _UsahaHubScreenState extends State<UsahaHubScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final textSecondary = BonColors.textSecondaryOf(context);
    final lowStockCount = context.select<ProductReceiptProvider, int>(
      (p) => p.lowStockCount,
    );

    final tiles = <_BentoTile>[
      _BentoTile(
        title: 'Buat Nota / BON',
        subtitle: 'Kirim WA & ekspor PDF',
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
      _BentoTile(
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
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const CashOpnameScreen(),
          ),
        ),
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
        return BonCard(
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
                    ),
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
        );
      },
    );
  }
}

class _BentoTile {
  const _BentoTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.badgeText,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? badgeText;
}
