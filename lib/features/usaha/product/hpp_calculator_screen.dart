import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/theme/bon_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/bon_card.dart';
import 'product_form_sheet.dart';

class HppCalculatorScreen extends StatefulWidget {
  const HppCalculatorScreen({super.key});

  @override
  State<HppCalculatorScreen> createState() => _HppCalculatorScreenState();
}

class _HppCalculatorScreenState extends State<HppCalculatorScreen> {
  final TextEditingController _productNameCtrl = TextEditingController();
  final TextEditingController _packagingCtrl = TextEditingController(text: '0');
  final TextEditingController _overheadCtrl = TextEditingController(text: '0');
  final TextEditingController _yieldCtrl = TextEditingController(text: '10');
  final TextEditingController _customMarginCtrl =
      TextEditingController(text: '35');

  final List<_IngredientRow> _ingredients = <_IngredientRow>[
    _IngredientRow(
      nameCtrl: TextEditingController(text: 'Bahan Utama'),
      costCtrl: TextEditingController(text: '25000'),
    ),
  ];

  double _selectedMarginPct = 40;

  @override
  void dispose() {
    _productNameCtrl.dispose();
    _packagingCtrl.dispose();
    _overheadCtrl.dispose();
    _yieldCtrl.dispose();
    _customMarginCtrl.dispose();
    for (final ing in _ingredients) {
      ing.dispose();
    }
    super.dispose();
  }

  int get _ingredientsTotal {
    var sum = 0;
    for (final ing in _ingredients) {
      sum += int.tryParse(ing.costCtrl.text.trim()) ?? 0;
    }
    return sum;
  }

  int get _batchTotalCost {
    final pkg = int.tryParse(_packagingCtrl.text.trim()) ?? 0;
    final overhead = int.tryParse(_overheadCtrl.text.trim()) ?? 0;
    return _ingredientsTotal + pkg + overhead;
  }

  int get _yieldCount {
    final raw = int.tryParse(_yieldCtrl.text.trim()) ?? 1;
    return raw <= 0 ? 1 : raw;
  }

  int get _hppPerUnit => (_batchTotalCost / _yieldCount).round();

  int _suggestedPriceForMargin(double marginPct) {
    final safePct = marginPct.clamp(1.0, 95.0);
    // Margin-on-selling-price: Price = HPP / (1 - margin)
    return (_hppPerUnit / (1 - (safePct / 100))).round();
  }

  void _addIngredient() {
    setState(() {
      _ingredients.add(
        _IngredientRow(
          nameCtrl: TextEditingController(),
          costCtrl: TextEditingController(text: '0'),
        ),
      );
    });
  }

  void _removeIngredient(int index) {
    if (_ingredients.length <= 1) return;
    setState(() {
      final removed = _ingredients.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _saveToCatalog() async {
    final suggested = _suggestedPriceForMargin(_selectedMarginPct);
    final created = await ProductFormSheet.show(
      context,
      prefillName: _productNameCtrl.text.trim(),
      prefillHpp: _hppPerUnit,
      prefillSellPrice: suggested,
      prefillUnit: 'porsi',
    );
    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${created.nama} disimpan ke Katalog Produk.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final suggestedPrice = _suggestedPriceForMargin(_selectedMarginPct);
    final profitPerUnit = suggestedPrice - _hppPerUnit;

    return Scaffold(
      appBar: AppBar(title: const Text('Kalkulator HPP & Harga Jual')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: <Widget>[
          BonCard(
            color: BonColors.emeraldStart.withValues(alpha: 0.08),
            borderColor: BonColors.emeraldStart.withValues(alpha: 0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'HPP Modal per Unit / Porsi',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatRp(_hppPerUnit),
                  style: BonTheme.moneyStyle(
                    const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: BonColors.emeraldStart,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total Modal Batch: ${CurrencyFormatter.formatRp(_batchTotalCost)} '
                  '÷ $_yieldCount porsi',
                  style: BonTheme.moneyStyle(
                    TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _productNameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Produk / Menu (Opsional)',
              hintText: 'Misal: Ayam Geprek Komplit / Es Kopi Susu',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Text(
                'Daftar Bahan Baku',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _addIngredient,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah Bahan'),
              ),
            ],
          ),
          ...List<Widget>.generate(_ingredients.length, (i) {
            final row = _ingredients[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 5,
                    child: TextField(
                      controller: row.nameCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Nama bahan',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: TextField(
                      controller: row.costCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        prefixText: 'Rp ',
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_ingredients.length > 1)
                    IconButton(
                      onPressed: () => _removeIngredient(i),
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: BonColors.expense,
                        size: 20,
                      ),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _packagingCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Kemasan / Cup',
                    prefixText: 'Rp ',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _overheadCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Gas / Listrik',
                    prefixText: 'Rp ',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _yieldCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Jumlah Hasil (Porsi / Unit)',
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Simulasi Target Margin Keuntungan',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <double>[30, 40, 50].map((pct) {
              final selected = _selectedMarginPct == pct;
              return ChoiceChip(
                label: Text(
                  'Margin ${pct.toInt()}% (${CurrencyFormatter.formatRp(_suggestedPriceForMargin(pct))})',
                ),
                selected: selected,
                onSelected: (_) => setState(() => _selectedMarginPct = pct),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _customMarginCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (v) {
                    final parsed = double.tryParse(v);
                    if (parsed != null && parsed > 0 && parsed < 95) {
                      setState(() => _selectedMarginPct = parsed);
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Margin Kustom (%)',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: BonCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Saran Harga Jual (${_selectedMarginPct.toInt()}%)',
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                      Text(
                        CurrencyFormatter.formatRp(suggestedPrice),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: BonColors.emeraldStart,
                          ),
                        ),
                      ),
                      Text(
                        'Laba: ${CurrencyFormatter.formatRp(profitPerUnit)}/unit',
                        style: TextStyle(fontSize: 11, color: textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _saveToCatalog,
              icon: const Icon(Icons.save_alt_rounded),
              label: const Text('Simpan ke Katalog Produk'),
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientRow {
  const _IngredientRow({required this.nameCtrl, required this.costCtrl});

  final TextEditingController nameCtrl;
  final TextEditingController costCtrl;

  void dispose() {
    nameCtrl.dispose();
    costCtrl.dispose();
  }
}
