import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/bon_card.dart';
import '../../../providers/settings_license_provider.dart';

class ModulesSettingsCard extends StatelessWidget {
  const ModulesSettingsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsLicenseProvider>();

    return BonCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.inventory_2_outlined),
            title: const Text(
              'Modul Katalog, Stok & HPP',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Potong stok otomatis & tampilkan menu Katalog/HPP',
            ),
            value: settings.enableStockModule,
            onChanged: settings.setEnableStockModule,
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.receipt_long_outlined),
            title: const Text(
              'Modul Nota Digital (BON)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Buat struk belanja WA, PDF & cetak thermal',
            ),
            value: settings.enableReceiptModule,
            onChanged: settings.setEnableReceiptModule,
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.account_balance_outlined),
            title: const Text(
              'Modul Pajak UMKM & KUR',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text(
              'Pelacak omzet bebas pajak 500 jt & paket PDF KUR',
            ),
            value: settings.enableTaxKurModule,
            onChanged: settings.setEnableTaxKurModule,
          ),
        ],
      ),
    );
  }
}
