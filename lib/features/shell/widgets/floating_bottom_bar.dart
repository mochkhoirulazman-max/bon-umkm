import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';

class FloatingBottomBar extends StatelessWidget {
  const FloatingBottomBar({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.onCenterAction,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onCenterAction;

  @override
  Widget build(BuildContext context) {
    final surface = BonColors.cardOf(context);
    final border = BonColors.borderOf(context);

    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          _NavTabItem(
            icon: Icons.account_balance_wallet_rounded,
            label: 'Beranda',
            selected: currentIndex == 0,
            onTap: () => onSelectTab(0),
          ),
          _NavTabItem(
            icon: Icons.menu_book_rounded,
            label: 'Kasbon',
            selected: currentIndex == 1,
            onTap: () => onSelectTab(1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: InkWell(
              onTap: onCenterAction,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 52,
                height: 48,
                decoration: BoxDecoration(
                  gradient: BonColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: BonColors.emeraldStart.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
          _NavTabItem(
            icon: Icons.storefront_rounded,
            label: 'Usaha',
            selected: currentIndex == 2,
            onTap: () => onSelectTab(2),
          ),
          _NavTabItem(
            icon: Icons.bar_chart_rounded,
            label: 'Laporan',
            selected: currentIndex == 3,
            onTap: () => onSelectTab(3),
          ),
        ],
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final color = selected ? BonColors.emeraldStart : textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
