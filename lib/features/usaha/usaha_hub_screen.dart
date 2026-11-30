import 'package:flutter/material.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';
import '../home/recurring_rules_screen.dart';
import 'cash_opname_screen.dart';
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

  void _showComingSoon(String title, String phaseLabel) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title siap diaktifkan pada $phaseLabel.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final textSecondary = BonColors.textSecondaryOf(context);

    final tiles = <_BentoTile>[
      _BentoTile(
        title: 'Multi-Dompet',
        subtitle: 'Tunai, Bank & QRIS',
        icon: Icons.account_balance_wallet_rounded,
        color: BonColors.bankQris,
        isReady: true,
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
        color: BonColors.emeraldStart,
        isReady: true,
        onTap: () => WalletTransferSheet.show(context),
      ),
      _BentoTile(
        title: 'Cash Opname Laci',
        subtitle: 'Hitung fisik tutup kas',
        icon: Icons.fact_check_rounded,
        color: BonColors.income,
        isReady: true,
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
        isReady: true,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const RecurringRulesScreen(),
          ),
        ),
      ),
      _BentoTile(
        title: 'Buat Nota / BON',
        subtitle: 'Kirim WA & cetak thermal',
        icon: Icons.receipt_long_rounded,
        color: BonColors.payable,
        isReady: false,
        onTap: () => _showComingSoon('Pembuat Nota Digital (BON)', 'Fase 2'),
      ),
      _BentoTile(
        title: 'Katalog & HPP',
        subtitle: 'Stok produk & margin',
        icon: Icons.inventory_2_rounded,
        color: BonColors.prive,
        isReady: false,
        onTap: () => _showComingSoon('Katalog Produk & Kalkulator HPP', 'Fase 2'),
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
                  if (!item.isReady)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: textSecondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'FASE 2',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: textSecondary,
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
    required this.isReady,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool isReady;
  final VoidCallback onTap;
}
