import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/wallet.dart';

class WalletStrip extends StatelessWidget {
  const WalletStrip({
    super.key,
    required this.wallets,
    required this.hideBalance,
    required this.onWalletTap,
    required this.onManageWallets,
  });

  final List<WalletWithBalance> wallets;
  final bool hideBalance;
  final ValueChanged<WalletWithBalance> onWalletTap;
  final VoidCallback onManageWallets;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);

    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: wallets.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == wallets.length) {
            return SizedBox(
              width: 116,
              child: BonCard(
                onTap: onManageWallets,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.add_circle_outline_rounded,
                      color: BonColors.emeraldStart,
                      size: 22,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kelola Dompet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final item = wallets[index];
          final accent = _colorForWalletType(item.tipe);
          return SizedBox(
            width: 158,
            child: BonCard(
              onTap: () => onWalletTap(item),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(_iconForWalletType(item.tipe), size: 16, color: accent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      CurrencyFormatter.formatRp(
                        item.saldoAkhir,
                        hide: hideBalance,
                      ),
                      style: BonTheme.moneyStyle(
                        const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Color _colorForWalletType(WalletType tipe) {
    switch (tipe) {
      case WalletType.tunai:
        return BonColors.income;
      case WalletType.bank:
        return BonColors.bankQris;
      case WalletType.ewallet:
        return BonColors.payable;
    }
  }

  IconData _iconForWalletType(WalletType tipe) {
    switch (tipe) {
      case WalletType.tunai:
        return Icons.payments_outlined;
      case WalletType.bank:
        return Icons.account_balance_outlined;
      case WalletType.ewallet:
        return Icons.qr_code_2_rounded;
    }
  }
}
