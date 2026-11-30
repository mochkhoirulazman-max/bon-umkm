import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';
import '../../providers/business_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../home/recurring_rules_screen.dart';
import '../paywall/paywall_screen.dart';
import '../usaha/business/business_form_sheet.dart';
import '../usaha/business/multi_business_sheet.dart';
import '../usaha/business/operator_profile_sheet.dart';
import '../usaha/printer/thermal_printer_screen.dart';
import '../usaha/wallet_management_screen.dart';
import 'audit_log_screen.dart';
import 'backup_restore_screen.dart';
import 'legal_document_sheet.dart';
import 'security_settings_screen.dart';
import 'widgets/appearance_settings_card.dart';
import 'widgets/modules_settings_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsLicenseProvider>();
    final activeBiz = context.watch<BusinessProvider>().activeBusiness;
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan BON')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: <Widget>[
          BonCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PaywallScreen()),
            ),
            color: BonColors.proCrownStart.withValues(alpha: 0.10),
            borderColor: BonColors.proCrownStart.withValues(alpha: 0.35),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.workspace_premium_rounded,
                  color: BonColors.proCrownEnd,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        settings.licenseState.activeTierLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        settings.hasProAccess
                            ? 'Semua fitur PRO terbuka penuh'
                            : 'Ketuk untuk lihat paket PRO & Trial 14 Hari',
                        style: TextStyle(fontSize: 11.5, color: textSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(context, 'Tampilan & Kenyamanan'),
          const AppearanceSettingsCard(),
          const SizedBox(height: 16),
          _sectionTitle(context, 'Modul Aktif (Sesuai Kebutuhan Usaha)'),
          const ModulesSettingsCard(),
          const SizedBox(height: 16),
          _sectionTitle(context, 'Usaha, Operasional & Pajak'),
          BonCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: <Widget>[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.edit_note_rounded,
                    color: BonColors.emeraldStart,
                  ),
                  title: const Text(
                    'Profil Usaha, Target Omzet & Pajak',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    activeBiz != null
                        ? '${activeBiz.nama} • Pajak ${activeBiz.tarifPajakPersen}%'
                        : 'Atur identitas & target usaha',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    if (activeBiz != null) {
                      BusinessFormSheet.show(context, editBusiness: activeBiz);
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.store_mall_directory_outlined,
                    color: BonColors.income,
                  ),
                  title: const Text(
                    'Kelola Multi-Usaha & Cabang',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => MultiBusinessSheet.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.badge_outlined,
                    color: BonColors.payable,
                  ),
                  title: Text(
                    'Operator Aktif (${settings.activeOperator})',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => OperatorProfileSheet.show(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: BonColors.bankQris,
                  ),
                  title: const Text(
                    'Kelola Multi-Dompet',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const WalletManagementScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.event_repeat_rounded,
                    color: BonColors.receivable,
                  ),
                  title: const Text(
                    'Transaksi Rutin & Pengingat',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RecurringRulesScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(context, 'Perangkat, Keamanan & Backup'),
          BonCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: <Widget>[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.print_outlined,
                    color: BonColors.emeraldStart,
                  ),
                  title: const Text(
                    'Printer Thermal Bluetooth (58/80mm)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    settings.printerName ?? 'Belum dipilih',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ThermalPrinterScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.lock_outline_rounded,
                    color: BonColors.payable,
                  ),
                  title: const Text(
                    'Keamanan PIN & Biometrik',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('Auto-lock: ${settings.autoLockTimeout.label}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SecuritySettingsScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.verified_user_outlined,
                    color: BonColors.income,
                  ),
                  title: const Text(
                    'Audit Log Hash-Chained SHA-256',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AuditLogScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.backup_outlined,
                    color: BonColors.bankQris,
                  ),
                  title: const Text(
                    'Backup & Restore (.bonbak & Google Drive)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BackupRestoreScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(context, 'Panduan & Dokumen Legal'),
          BonCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: <Widget>[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.help_outline_rounded,
                    color: BonColors.emeraldStart,
                  ),
                  title: const Text(
                    'Ulangi Semua Panduan Sorotan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Tampilkan kembali tur fitur singkat saat membuka menu',
                  ),
                  onTap: () async {
                    await settings.resetAllTours();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Panduan sorotan direset dan akan muncul lagi di tiap tab.',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text(
                    'Kebijakan Privasi',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => LegalDocumentSheet.showPrivacy(context),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined),
                  title: const Text(
                    'Syarat & Ketentuan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => LegalDocumentSheet.showTerms(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                AppConstants.developerFooter,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: textSecondary,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}
