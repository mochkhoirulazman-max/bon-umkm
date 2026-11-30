import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../data/models/business.dart';
import '../../../data/models/wallet.dart';

class QuickEntryChipSelectors extends StatelessWidget {
  const QuickEntryChipSelectors({
    super.key,
    required this.wallets,
    required this.selectedWalletId,
    required this.onSelectWallet,
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelectCategory,
  });

  final List<WalletWithBalance> wallets;
  final String selectedWalletId;
  final ValueChanged<String> onSelectWallet;
  final List<CategoryModel> categories;
  final String? selectedCategoryId;
  final ValueChanged<String> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Dompet',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: wallets.map((w) {
            return ChoiceChip(
              label: Text(w.nama),
              selected: w.id == selectedWalletId,
              onSelected: (_) => onSelectWallet(w.id),
            );
          }).toList(),
        ),
        if (categories.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            'Kategori',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: categories.map((c) {
              return ChoiceChip(
                label: Text(c.nama),
                selected: c.id == selectedCategoryId,
                onSelected: (_) => onSelectCategory(c.id),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
