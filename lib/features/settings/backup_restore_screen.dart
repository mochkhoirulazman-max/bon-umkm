import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../core/utils/pro_gate_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../providers/app_refresh_coordinator.dart';
import '../../providers/settings_license_provider.dart';
import '../../services/backup_service.dart';
import '../../services/google_drive_backup_service.dart';
import 'widgets/backup_password_dialog.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _busy = false;
  GoogleSignInAccount? _driveAccount;
  DriveBackupMetadata? _driveMeta;

  @override
  void initState() {
    super.initState();
    _initDriveSession();
  }

  Future<void> _initDriveSession() async {
    final drive = context.read<GoogleDriveBackupService>();
    final account = await drive.tryRestoreSession();
    if (!mounted) return;
    setState(() => _driveAccount = account);
    if (account != null) {
      await _refreshDriveMetadata();
    }
  }

  Future<void> _refreshDriveMetadata() async {
    try {
      final drive = context.read<GoogleDriveBackupService>();
      final meta = await drive.getLatestBackupMetadata();
      if (!mounted) return;
      setState(() => _driveMeta = meta);
      if (meta?.modifiedTime != null) {
        await context
            .read<SettingsLicenseProvider>()
            .setLastDriveBackupAt(meta!.modifiedTime);
      }
    } catch (_) {
      // Abaikan jika offline saat membuka halaman.
    }
  }

  Future<void> _exportLocal() async {
    final password = await BackupPasswordDialog.promptCreatePassword(context);
    if (password == null || !mounted) return;

    final backupService = context.read<BackupService>();
    setState(() => _busy = true);
    try {
      final bytes = await backupService.createEncryptedBackupBytes(password);
      final fileName = BackupService.defaultBackupFileName();
      final savedPath = await backupService.saveBytesWithSaf(
        bytes: bytes,
        fileName: fileName,
      );
      if (!mounted) return;
      if (savedPath != null && savedPath.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup tersimpan: $savedPath')),
        );
      } else {
        await backupService.shareBackupBytes(bytes: bytes, fileName: fileName);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat backup: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareLocalBackup() async {
    final password = await BackupPasswordDialog.promptCreatePassword(context);
    if (password == null || !mounted) return;

    final backupService = context.read<BackupService>();
    setState(() => _busy = true);
    try {
      final bytes = await backupService.createEncryptedBackupBytes(password);
      final fileName = BackupService.defaultBackupFileName();
      await backupService.shareBackupBytes(bytes: bytes, fileName: fileName);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan backup: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreLocal() async {
    final backupService = context.read<BackupService>();
    final coordinator = context.read<AppRefreshCoordinator>();
    final operatorNama = context.read<SettingsLicenseProvider>().activeOperator;

    final picked = await backupService.pickLocalBackupFile();
    if (picked == null || !mounted) return;

    final password = await BackupPasswordDialog.promptUnlockPassword(
      context,
      sourceLabel: picked.name,
    );
    if (password == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await backupService.restoreFromEncryptedBytes(
        picked.bytes,
        password,
        operatorNama: operatorNama,
      );
      await coordinator.refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Restore berhasil! Seluruh data pembukuan diperbarui.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInDrive() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Auto-Backup Google Drive',
      reason:
          'Backup Lokal .bonbak gratis selamanya. Cadangan cloud Google Drive adalah fitur BON PRO.',
    )) {
      return;
    }
    setState(() => _busy = true);
    try {
      final drive = context.read<GoogleDriveBackupService>();
      final account = await drive.signIn();
      if (!mounted) return;
      setState(() => _driveAccount = account);
      await _refreshDriveMetadata();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOutDrive() async {
    final drive = context.read<GoogleDriveBackupService>();
    await drive.signOut();
    if (!mounted) return;
    setState(() {
      _driveAccount = null;
      _driveMeta = null;
    });
  }

  Future<void> _backupToDrive() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Auto-Backup Google Drive',
    )) {
      return;
    }
    final password = await BackupPasswordDialog.promptCreatePassword(context);
    if (password == null || !mounted) return;

    final backupService = context.read<BackupService>();
    final drive = context.read<GoogleDriveBackupService>();
    final settings = context.read<SettingsLicenseProvider>();

    setState(() => _busy = true);
    try {
      final bytes = await backupService.createEncryptedBackupBytes(password);
      final meta = await drive.uploadBackup(bytes);
      final stamp = meta.modifiedTime ?? DateTime.now().toUtc().toIso8601String();
      await settings.setLastDriveBackupAt(stamp);
      if (!mounted) return;
      setState(() => _driveMeta = meta);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup terenkripsi berhasil diunggah ke Google Drive!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreFromDrive() async {
    if (!ProGateHelper.requirePro(
      context,
      featureName: 'Restore dari Google Drive',
    )) {
      return;
    }
    final password = await BackupPasswordDialog.promptUnlockPassword(
      context,
      sourceLabel: 'Google Drive (drive.appdata)',
    );
    if (password == null || !mounted) return;

    final backupService = context.read<BackupService>();
    final drive = context.read<GoogleDriveBackupService>();
    final coordinator = context.read<AppRefreshCoordinator>();
    final operatorNama = context.read<SettingsLicenseProvider>().activeOperator;

    setState(() => _busy = true);
    try {
      final bytes = await drive.downloadLatestBackup();
      await backupService.restoreFromEncryptedBytes(
        bytes,
        password,
        operatorNama: operatorNama,
      );
      await coordinator.refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Restore dari Google Drive berhasil & terverifikasi!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formatLastBackup(String? iso) {
    if (iso == null || iso.isEmpty) return 'Belum pernah';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return '${DateHelper.formatShortDate(DateHelper.toLocalDateKey(dt))} '
        '${DateHelper.formatTimeFromIso(iso)}';
  }

  @override
  Widget build(BuildContext context) {
    final lastDriveAt = context.select<SettingsLicenseProvider, String?>(
      (p) => p.lastDriveBackupAt,
    );
    final hasPro = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hasProAccess,
    );
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore Terenkripsi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: <Widget>[
          if (_busy) const LinearProgressIndicator(color: BonColors.emeraldStart),
          const SizedBox(height: 6),
          BonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.sd_storage_outlined, color: BonColors.emeraldStart),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Backup Lokal (.bonbak AES-256-GCM)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Ekspor seluruh buku kas, nota, produk, kasbon & audit log dalam 1 file terenkripsi anti-tamper.',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _exportLocal,
                    icon: const Icon(Icons.save_alt_rounded, size: 18),
                    label: const Text('Simpan File .bonbak ke HP'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _shareLocalBackup,
                        icon: const Icon(Icons.share_outlined, size: 17),
                        label: const Text('Kirim / Share'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _restoreLocal,
                        icon: const Icon(Icons.restore_rounded, size: 17),
                        label: const Text('Pulihkan File'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(Icons.cloud_done_outlined, color: BonColors.bankQris),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Google Drive Pribadi (drive.appdata)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (!hasPro) ...<Widget>[
                  const SizedBox(height: 6),
                  const ProCrownMiniBadge(),
                ],
                const SizedBox(height: 6),
                Text(
                  'File disimpan tersembunyi khusus aplikasi di Google Drive Anda — tidak terlihat di folder umum & tidak bisa diedit sembarangan.',
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                const SizedBox(height: 10),
                if (_driveAccount == null)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _signInDrive,
                      icon: const Icon(Icons.login_rounded, size: 18),
                      label: const Text('Hubungkan Akun Google'),
                    ),
                  )
                else ...<Widget>[
                  Text(
                    'Akun terhubung: ${_driveAccount!.email}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Backup terakhir: ${_formatLastBackup(_driveMeta?.modifiedTime ?? lastDriveAt)}',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _backupToDrive,
                      icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                      label: const Text('Backup ke Google Drive Sekarang'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _restoreFromDrive,
                          icon: const Icon(
                            Icons.cloud_download_outlined,
                            size: 17,
                          ),
                          label: const Text('Pulihkan Drive'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _busy ? null : _signOutDrive,
                        child: const Text('Putus Akun'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
