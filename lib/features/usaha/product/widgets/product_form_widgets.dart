import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/bon_colors.dart';
import '../../../../core/theme/bon_theme.dart';
import '../../../../core/utils/currency_formatter.dart';

class ProductPhotoNameRow extends StatelessWidget {
  const ProductPhotoNameRow({
    super.key,
    required this.photoPath,
    required this.nameController,
    required this.onPickPhoto,
  });

  final String? photoPath;
  final TextEditingController nameController;
  final VoidCallback onPickPhoto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        InkWell(
          onTap: onPickPhoto,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: BonColors.emeraldStart.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: BonColors.borderOf(context)),
            ),
            child: photoPath != null && photoPath!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image(
                      image: ResizeImage(
                        FileImage(File(photoPath!)),
                        width: 240,
                      ),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.add_a_photo_outlined),
                    ),
                  )
                : const Icon(
                    Icons.add_a_photo_outlined,
                    color: BonColors.emeraldStart,
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama Produk / Menu'),
          ),
        ),
      ],
    );
  }
}

class ProductMarginBadge extends StatelessWidget {
  const ProductMarginBadge({
    super.key,
    required this.hpp,
    required this.sellPrice,
  });

  final int hpp;
  final int sellPrice;

  @override
  Widget build(BuildContext context) {
    final marginRp = sellPrice - hpp;
    final marginPct = sellPrice > 0 ? ((marginRp / sellPrice) * 100) : 0.0;
    final color = marginRp >= 0 ? BonColors.income : BonColors.expense;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Margin Keuntungan: ${CurrencyFormatter.formatRp(marginRp)} '
        '(${marginPct.toStringAsFixed(1)}%)',
        style: BonTheme.moneyStyle(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
        ),
      ),
    );
  }
}
