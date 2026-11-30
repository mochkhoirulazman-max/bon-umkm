import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';

class QuickEntryMdrBox extends StatelessWidget {
  const QuickEntryMdrBox({
    super.key,
    required this.controller,
    required this.isPercent,
    required this.grossAmount,
    required this.mdrAmount,
    required this.netAmount,
    required this.onTogglePercent,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool isPercent;
  final int grossAmount;
  final int mdrAmount;
  final int netAmount;
  final ValueChanged<bool> onTogglePercent;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: BonColors.bankQris.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BonColors.bankQris.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onChanged: (_) => onChanged(),
                  decoration: InputDecoration(
                    labelText: isPercent
                        ? 'Persentase MDR (%)'
                        : 'Nominal Biaya (Rp)',
                    hintText: isPercent ? '0.7' : '1500',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(value: true, label: Text('%')),
                  ButtonSegment<bool>(value: false, label: Text('Rp')),
                ],
                selected: <bool>{isPercent},
                onSelectionChanged: (val) => onTogglePercent(val.first),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Bruto: ${CurrencyFormatter.formatRp(grossAmount)} • '
            'Biaya: ${CurrencyFormatter.formatRp(mdrAmount)} • '
            'Bersih Dompet: ${CurrencyFormatter.formatRp(netAmount)}',
            style: BonTheme.moneyStyle(
              TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class QuickEntryPhotoRow extends StatelessWidget {
  const QuickEntryPhotoRow({
    super.key,
    required this.photoPath,
    required this.onPickCamera,
    required this.onPickGallery,
    required this.onRemove,
  });

  final String? photoPath;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Row(
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: onPickCamera,
          icon: const Icon(Icons.camera_alt_outlined, size: 18),
          label: const Text('Foto Nota'),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          onPressed: onPickGallery,
          icon: const Icon(Icons.photo_library_outlined, size: 18),
          label: const Text('Galeri'),
        ),
        const Spacer(),
        if (photoPath != null && photoPath!.isNotEmpty)
          Stack(
            alignment: Alignment.topRight,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image(
                  image: ResizeImage(
                    FileImage(File(photoPath!)),
                    width: 240,
                  ),
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 48,
                    height: 48,
                    color: textSecondary.withValues(alpha: 0.15),
                    child: const Icon(Icons.broken_image_outlined, size: 20),
                  ),
                ),
              ),
              InkWell(
                onTap: onRemove,
                child: Container(
                  decoration: const BoxDecoration(
                    color: BonColors.expense,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: const Icon(Icons.close, size: 12, color: Colors.white),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
