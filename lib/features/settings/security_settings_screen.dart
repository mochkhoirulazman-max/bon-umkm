import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/models/app_settings_models.dart';
import '../../providers/settings_license_provider.dart';
import '../../services/app_lock_service.dart';
import 'app_lock_screen.dart';
import 'audit_log_screen.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  bool _loading = true;
  bool _pinEnabled = false;
  bool _bioEnabled = false;
  bool _bioAvailable = false;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final lock = context.read<AppLockService>();
    final pinOn = await lock.isPinEnabled();
    final bioOn = await lock.isBiometricEnabled();
    final bioAvail = await lock.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _pinEnabled = pinOn;
      _bioEnabled = bioOn;
      _bioAvailable = bioAvail;
      _loading = false;
    });
  }

  Future<void> _togglePin(bool enable) async {
    final lock = context.read<AppLockService>();
    if (enable) {
      final created = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => AppLockScreen(
            mode: AppLockMode.setup,
            appLockService: lock,
          ),
        ),
      );
      if (created == true && mounted) {
        await _loadState();
      }
      return;
    }

    final verified = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AppLockScreen(
          mode: AppLockMode.verifyBeforeDisable,
          appLockService: lock,
        ),
      ),
    );
    if (verified == true) {
      await lock.disablePin();
      if (!mounted) return;
      await _loadState();
    }
  }

  Future<void> _changePin() async {
    final lock = context.read<AppLockService>();
    final verified = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AppLockScreen(
          mode: AppLockMode.verifyBeforeDisable,
          appLockService: lock,
        ),
      ),
    );
    if (verified != true || !mounted) return;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AppLockScreen(
          mode: AppLockMode.setup,
          appLockService: lock,
        ),
      ),
    );
    if (mounted) await _loadState();
  }

  Future<void> _toggleBiometric(bool enable) async {
    if (enable &&
        !ProGateHelper.requirePro(
          context,
          featureName: 'Kunci Biometrik (Sidik Jari / Wajah)',
          reason:
              'Kunci PIN 4–6 digit gratis selamanya. Buka kunci Biometrik merupakan fitur BON PRO.',
        )) {
      return;
    }
    final lock = context.read<AppLockService>();
    if (!_pinEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aktifkan PIN Keamanan terlebih dahulu.'),
        ),
      );
      return;
    }
    if (enable) {
      final ok = await lock.authenticateBiometric(
        reason: 'Aktifkan buka kunci sidik jari / wajah untuk BON',
      );
      if (!ok || !mounted) return;
    }
    await lock.setBiometricEnabled(enable);
    if (mounted) await _loadState();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsLicenseProvider>();
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Keamanan PIN & Audit')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: BonColors.emeraldStart),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: <Widget>[
                BonCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Column(
                    children: <Widget>[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: const Icon(Icons.pin_outlined),
                        title: const Text(
                          'Kunci PIN Aplikasi (4–6 Digit)',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Disimpan terenkripsi di Keystore perangkat',
                        ),
                        value: _pinEnabled,
                        onChanged: _togglePin,
                      ),
                      if (_pinEnabled) ...<Widget>[
                        const Divider(height: 1),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.password_rounded),
                          title: const Text(
                            'Ubah PIN Keamanan',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: _changePin,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.fingerprint_rounded),
                          title: Row(
                            children: <Widget>[
                              const Flexible(
                                child: Text(
                                  'Buka Kunci Biometrik',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (!settings.hasProAccess) ...<Widget>[
                                const SizedBox(width: 6),
                                const ProCrownMiniBadge(compact: true),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            _bioAvailable
                                ? 'Sidik jari atau Face Unlock dengan cadangan PIN'
                                : 'Biometrik belum terdaftar di perangkat ini',
                          ),
                          value: _bioEnabled && _bioAvailable,
                          onChanged: _bioAvailable ? _toggleBiometric : null,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                BonCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Kunci Otomatis Saat Keluar Aplikasi',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Berlaku jika Kunci PIN Aplikasi aktif.',
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: AutoLockTimeout.values.map((option) {
                          final selected = settings.autoLockTimeout == option;
                          return ChoiceChip(
                            label: Text(option.label),
                            selected: selected,
                            onSelected: (_) =>
                                settings.setAutoLockTimeout(option),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                BonCard(
                  padding: EdgeInsets.zero,
                  child: Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      leading: const Icon(
                        Icons.verified_user_outlined,
                        color: BonColors.emeraldStart,
                      ),
                      title: const Text(
                        'Audit Log Hash-Chained SHA-256',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Verifikasi keaslian & integritas semua mutasi kas',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AuditLogScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
