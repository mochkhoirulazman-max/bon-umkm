import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/wallet.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/settings_license_provider.dart';
import 'cash_opname_screen.dart';
import 'wallet_transfer_sheet.dart';

class WalletManagementScreen extends StatelessWidget {
  const WalletManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wallets = context.watch<CashbookProvider>().wallets;
    final totalKas = context.watch<CashbookProvider>().totalKas;
    final settings = context.watch<SettingsLicenseProvider>();
    final hideBalance = settings.hideBalance;
    final hasPro = settings.hasProAccess;
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Multi-Dompet Usaha'),
        actions: <Widget>[
          TextButton.icon(
            onPressed: () => WalletTransferSheet.show(context),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('Pindah'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (!ProGateHelper.canAddWallet(
            hasProAccess: hasPro,
            currentCount: wallets.length,
          )) {
            ProGateHelper.requirePro(
              context,
              featureName: 'Multi-Dompet (Bank & QRIS)',
              reason:
                  'Paket Gratis mencakup 1 dompet utama (Laci Tunai). Upgrade BON PRO untuk tambah dompet Bank, E-Wallet & QRIS.',
            );
            return;
          }
          _showAddWalletSheet(context);
        },
        backgroundColor: BonColors.emeraldStart,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text('Tambah Dompet'),
            if (!hasPro && wallets.isNotEmpty) ...<Widget>[
              const SizedBox(width: 6),
              const ProCrownMiniBadge(compact: true),
            ],
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: <Widget>[
          BonCard(
            color: BonColors.emeraldStart.withValues(alpha: 0.08),
            borderColor: BonColors.emeraldStart.withValues(alpha: 0.25),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: BonColors.emeraldStart,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Total Kas Seluruh Dompet',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.formatRp(totalKas, hide: hideBalance),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: BonColors.emeraldStart,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    if (!ProGateHelper.requirePro(
                      context,
                      featureName: 'Cash Opname Pecahan',
                    )) {
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CashOpnameScreen(),
                      ),
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Opname'),
                      if (!hasPro) ...<Widget>[
                        const SizedBox(width: 4),
                        const ProCrownMiniBadge(compact: true),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...wallets.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: BonCard(
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: BonColors.bankQris.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _iconForType(item.tipe),
                        color: BonColors.bankQris,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  item.nama,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (item.wallet.isDefault)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BonColors.emeraldStart
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'UTAMA',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: BonColors.emeraldStart,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.tipe.label,
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        Text(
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
                        if (!item.wallet.isDefault)
                          InkWell(
                            onTap: () => _confirmArchive(context, item),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'Arsipkan',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  IconData _iconForType(WalletType tipe) {
    switch (tipe) {
      case WalletType.tunai:
        return Icons.payments_outlined;
      case WalletType.bank:
        return Icons.account_balance_outlined;
      case WalletType.ewallet:
        return Icons.qr_code_2_rounded;
    }
  }

  Future<void> _confirmArchive(
    BuildContext context,
    WalletWithBalance item,
  ) async {
    final hasBalance = item.saldoAkhir != 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Arsipkan ${item.nama}?'),
        content: Text(
          hasBalance
              ? 'Dompet ini masih bersaldo '
                  '${CurrencyFormatter.formatRp(item.saldoAkhir)}. '
                  'Jika dilanjutkan, sistem akan membuat jurnal penyeimbang '
                  'otomatis agar pembukuan tetap 0 selisih.'
              : 'Dompet yang diarsipkan akan disembunyikan dari daftar aktif.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    await context.read<CashbookProvider>().archiveWallet(
      walletId: item.id,
      forceZeroAdjust: hasBalance,
    );
  }

  Future<void> _showAddWalletSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final saldoCtrl = TextEditingController();
    var selectedType = WalletType.bank;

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
                'Tambah Dompet Baru',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Dompet',
                  hintText: 'Misal: BRI Usaha / QRIS DANA',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<WalletType>(
                initialValue: selectedType,
                decoration: const InputDecoration(labelText: 'Jenis Dompet'),
                items: WalletType.values
                    .map(
                      (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedType = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: saldoCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Saldo Awal (Opsional)',
                  prefixText: 'Rp ',
                  hintText: '0',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () async {
                    final nama = nameCtrl.text.trim();
                    if (nama.isEmpty) return;
                    final saldo = int.tryParse(saldoCtrl.text.trim()) ?? 0;
                    final bizId =
                        context.read<BusinessProvider>().activeBusiness?.id;
                    if (bizId == null) return;
                    await context.read<CashbookProvider>().createWallet(
                      businessId: bizId,
                      nama: nama,
                      tipe: selectedType,
                      saldoAwal: saldo,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                  },
                  child: const Text('Simpan Dompet'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    saldoCtrl.dispose();
  }
}
