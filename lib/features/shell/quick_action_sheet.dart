import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../data/models/transaction.dart';
import '../../providers/settings_license_provider.dart';
import '../home/quick_entry_sheet.dart';
import '../kasbon/debt_form_sheet.dart';
import '../usaha/receipt/receipt_builder_screen.dart';
import '../usaha/wallet_transfer_sheet.dart';

class QuickActionSheet extends StatelessWidget {
  const QuickActionSheet({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<int> onNavigateTab,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => QuickActionSheet(onNavigateTab: onNavigateTab),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final enableReceipt = context.select<SettingsLicenseProvider, bool>(
      (p) => p.enableReceiptModule,
    );

    final items = <_QuickActionItem>[
      _QuickActionItem(
        label: 'Pemasukan',
        subtitle: 'Catat penjualan / masuk',
        icon: Icons.south_west_rounded,
        color: BonColors.income,
        onTap: () {
          Navigator.pop(context);
          QuickEntrySheet.show(context, initialType: TransactionType.masuk);
        },
      ),
      _QuickActionItem(
        label: 'Pengeluaran',
        subtitle: 'Kulakan / operasional',
        icon: Icons.north_east_rounded,
        color: BonColors.expense,
        onTap: () {
          Navigator.pop(context);
          QuickEntrySheet.show(context, initialType: TransactionType.keluar);
        },
      ),
      if (enableReceipt)
        _QuickActionItem(
          label: 'Buat Nota / BON',
          subtitle: 'Struk WA, PDF & stok',
          icon: Icons.receipt_long_outlined,
          color: BonColors.emeraldStart,
          onTap: () {
            Navigator.pop(context);
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ReceiptBuilderScreen(),
              ),
            );
          },
        ),
      _QuickActionItem(
        label: 'Catat Kasbon',
        subtitle: 'Piutang & utang tempo',
        icon: Icons.menu_book_outlined,
        color: BonColors.receivable,
        onTap: () {
          Navigator.pop(context);
          onNavigateTab(1);
          DebtFormSheet.show(context);
        },
      ),
      _QuickActionItem(
        label: 'Ambil Pribadi',
        subtitle: 'Prive (tak potong laba)',
        icon: Icons.person_outline_rounded,
        color: BonColors.prive,
        onTap: () {
          Navigator.pop(context);
          QuickEntrySheet.show(context, initialType: TransactionType.prive);
        },
      ),
      _QuickActionItem(
        label: 'Pindah Dompet',
        subtitle: 'Tarik / cairkan QRIS',
        icon: Icons.swap_horiz_rounded,
        color: BonColors.bankQris,
        onTap: () {
          Navigator.pop(context);
          WalletTransferSheet.show(context);
        },
      ),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Aksi Cepat BON',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.15,
              ),
              itemBuilder: (context, index) {
                final item = items[index];
                return InkWell(
                  onTap: item.onTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: item.color.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: item.color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(item.icon, color: item.color, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionItem {
  const _QuickActionItem({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}
