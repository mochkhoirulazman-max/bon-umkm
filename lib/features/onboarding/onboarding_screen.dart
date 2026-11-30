import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/business.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/debt_provider.dart';
import '../../providers/product_receipt_provider.dart';
import '../../providers/report_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _saldoController = TextEditingController();
  BusinessType _selectedType = BusinessType.warungToko;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _saldoController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final nama = _nameController.text.trim();
    if (nama.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama usaha Anda dulu.')),
      );
      return;
    }

    final saldoDigits = _saldoController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final saldoAwal = int.tryParse(saldoDigits) ?? 0;

    setState(() => _isSaving = true);
    try {
      final bizProvider = context.read<BusinessProvider>();
      final cashProvider = context.read<CashbookProvider>();
      final debtProvider = context.read<DebtProvider>();
      final prodProvider = context.read<ProductReceiptProvider>();
      final reportProvider = context.read<ReportProvider>();
      final biz = await bizProvider.completeOnboarding(
        nama: nama,
        jenisUsaha: _selectedType,
        saldoAwalTunai: saldoAwal,
      );
      await Future.wait<void>(<Future<void>>[
        cashProvider.refreshAll(biz.id),
        debtProvider.refreshAll(biz.id),
        prodProvider.refreshAll(biz.id),
        reportProvider.refreshAll(biz),
      ]);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyiapkan usaha: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final seedPreview = AppConstants.categoriesForBusinessType(
      _selectedType.code,
    ).where((c) => c.tipe == 'MASUK' || c.tipe == 'KELUAR').take(4).toList();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: BonColors.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Selamat Datang di BON',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Simpel di depan, akurat 0 selisih di belakang',
                          style: TextStyle(fontSize: 13, color: textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                '1. Nama Usaha Anda',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Misal: Warung Berkah / Bakso Mas Budi',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '2. Pilih Jenis Usaha',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'BON otomatis menyiapkan kategori & 1 dompet Laci Tunai.',
                style: TextStyle(fontSize: 12, color: textSecondary),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: BusinessType.values.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.55,
                ),
                itemBuilder: (context, index) {
                  final type = BusinessType.values[index];
                  final selected = type == _selectedType;
                  return BonCard(
                    onTap: () => setState(() => _selectedType = type),
                    borderColor: selected ? BonColors.emeraldStart : null,
                    color: selected
                        ? BonColors.emeraldStart.withValues(alpha: 0.08)
                        : null,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              _iconForType(type),
                              size: 20,
                              color: selected
                                  ? BonColors.emeraldStart
                                  : textSecondary,
                            ),
                            const Spacer(),
                            if (selected)
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: BonColors.emeraldStart,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          type.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          type.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: textSecondary),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              BonCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Kategori siap pakai untuk ${_selectedType.label}:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: seedPreview.map((s) {
                        final color = BonColors.parseHex(s.colorHex);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            s.nama,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '3. Saldo Awal Laci Tunai (Opsional)',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _saldoController,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  hintText: '0 (bisa diisi nanti)',
                  prefixText: 'Rp ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: BonColors.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Mulai Catat Kas',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconForType(BusinessType type) {
    switch (type) {
      case BusinessType.warungToko:
        return Icons.store_rounded;
      case BusinessType.kulinerPkl:
        return Icons.restaurant_rounded;
      case BusinessType.rumahanOnline:
        return Icons.local_shipping_rounded;
      case BusinessType.jasa:
        return Icons.handyman_rounded;
    }
  }
}
