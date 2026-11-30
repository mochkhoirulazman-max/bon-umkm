import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/opname.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';

class RecurringRulesScreen extends StatelessWidget {
  const RecurringRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final rules = context.watch<CashbookProvider>().recurringRules;
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi Rutin & Pengingat')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddRuleDialog(context),
        backgroundColor: BonColors.emeraldStart,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Jadwal'),
      ),
      body: rules.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Belum ada jadwal transaksi rutin.\n'
                  'Tambahkan sewa tempat, listrik, gaji, atau cicilan KUR.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: textSecondary),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: rules.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final rule = rules[index];
                final isIncome = rule.tipe == 'MASUK';
                final accent = isIncome ? BonColors.income : BonColors.expense;
                return BonCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              rule.judul,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Switch(
                            value: rule.isActive,
                            onChanged: (val) {
                              context
                                  .read<CashbookProvider>()
                                  .toggleRecurringRule(rule.id, val);
                            },
                          ),
                        ],
                      ),
                      Text(
                        CurrencyFormatter.formatRp(rule.nominal),
                        style: BonTheme.moneyStyle(
                          TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${rule.frekuensi.label} • Jatuh tempo: '
                        '${DateHelper.formatShortDate(rule.tanggalBerikutnya)}',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          ElevatedButton.icon(
                            onPressed: rule.isActive
                                ? () async {
                                    await context
                                        .read<CashbookProvider>()
                                        .executeRecurringRule(rule.id);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${rule.judul} berhasil dicatat.',
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                            icon: const Icon(Icons.bolt_rounded, size: 16),
                            label: const Text('Catat 1-Klik'),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: () {
                              context
                                  .read<CashbookProvider>()
                                  .deleteRecurringRule(rule.id);
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: BonColors.expense,
                            ),
                            tooltip: 'Hapus Jadwal',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Future<void> _showAddRuleDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final wallets = context.read<CashbookProvider>().wallets;
    if (wallets.isEmpty) return;

    var selectedWalletId = wallets.first.id;
    var selectedFreq = RecurringFrequency.bulanan;
    var selectedType = 'KELUAR';
    final today = DateHelper.toLocalDateKey(DateTime.now());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Jadwal Transaksi Rutin',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Pengeluaran/Pemasukan',
                  hintText: 'Misal: Sewa Kios / Token Listrik / Cicilan KUR',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Nominal',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedType,
                      decoration: const InputDecoration(labelText: 'Jenis'),
                      items: const <DropdownMenuItem<String>>[
                        DropdownMenuItem(value: 'KELUAR', child: Text('Keluar')),
                        DropdownMenuItem(value: 'MASUK', child: Text('Masuk')),
                      ],
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedType = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<RecurringFrequency>(
                      initialValue: selectedFreq,
                      decoration: const InputDecoration(labelText: 'Frekuensi'),
                      items: RecurringFrequency.values
                          .map(
                            (f) => DropdownMenuItem(
                              value: f,
                              child: Text(f.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => selectedFreq = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedWalletId,
                decoration: const InputDecoration(labelText: 'Dompet'),
                items: wallets
                    .map(
                      (w) => DropdownMenuItem(value: w.id, child: Text(w.nama)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedWalletId = v);
                },
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final judul = titleCtrl.text.trim();
                    final nominal = int.tryParse(amountCtrl.text.trim()) ?? 0;
                    if (judul.isEmpty || nominal <= 0) return;

                    final bizProvider = context.read<BusinessProvider>();
                    final bizId = bizProvider.activeBusiness?.id;
                    if (bizId == null) return;
                    final cats = bizProvider.categoriesForType(selectedType);

                    await context.read<CashbookProvider>().addRecurringRule(
                      businessId: bizId,
                      walletId: selectedWalletId,
                      categoryId: cats.isNotEmpty ? cats.first.id : null,
                      judul: judul,
                      tipe: selectedType,
                      nominal: nominal,
                      frekuensi: selectedFreq,
                      tanggalBerikutnya: today,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  },
                  child: const Text('Simpan Jadwal'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    amountCtrl.dispose();
  }
}
