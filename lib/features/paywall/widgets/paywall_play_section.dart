import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/widgets/bon_card.dart';

class PaywallPlaySection extends StatelessWidget {
  const PaywallPlaySection({
    super.key,
    required this.selectedPlanId,
    required this.storeProducts,
    required this.busy,
    required this.onBuyPlan,
    required this.onRestorePurchases,
  });

  final String selectedPlanId;
  final List<ProductDetails> storeProducts;
  final bool busy;
  final VoidCallback onBuyPlan;
  final VoidCallback onRestorePurchases;

  String _priceLabel() {
    for (final item in storeProducts) {
      if (item.id == selectedPlanId) {
        return item.price;
      }
    }
    switch (selectedPlanId) {
      case 'bon_pro_monthly':
        return 'Rp 19.000 / bulan';
      case 'bon_pro_lifetime':
        return 'Rp 349.000 sekali bayar';
      case 'bon_pro_yearly':
      default:
        return 'Rp 149.000 / tahun';
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return BonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(Icons.shop_rounded, color: BonColors.emeraldStart),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pembayaran Resmi Google Play',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Mendukung GoPay, DANA, OVO, ShopeePay, QRIS Play, pulsa, maupun kartu debit/kredit melalui Google Play Billing.',
            style: TextStyle(fontSize: 12, color: textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: busy ? null : onBuyPlan,
              icon: const Icon(Icons.workspace_premium_rounded, size: 20),
              label: Text(
                busy
                    ? 'Memproses Google Play...'
                    : 'Langganan / Beli (${_priceLabel()})',
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : onRestorePurchases,
            icon: const Icon(Icons.restore_rounded, size: 18),
            label: const Text('Pulihkan Pembelian'),
          ),
        ],
      ),
    );
  }
}
