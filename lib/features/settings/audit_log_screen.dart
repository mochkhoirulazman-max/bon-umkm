import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/audit_repo.dart';

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  final AuditRepository _auditRepo = const AuditRepository();

  bool _loading = true;
  bool _verifying = false;
  List<AuditLogEntry> _logs = const <AuditLogEntry>[];
  AuditVerificationResult? _verification;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _loading = true);
    final appDb = context.read<AppDatabase>();
    final logs = await _auditRepo.getAuditLogs(appDb, limit: 200);
    final check = await _auditRepo.verifyChainIntegrity(appDb);
    if (!mounted) return;
    setState(() {
      _logs = logs;
      _verification = check;
      _loading = false;
    });
  }

  Future<void> _runManualVerification() async {
    setState(() => _verifying = true);
    final appDb = context.read<AppDatabase>();
    final check = await _auditRepo.verifyChainIntegrity(appDb);
    if (!mounted) return;
    setState(() {
      _verification = check;
      _verifying = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          check.isValid ? 'Rantai SHA-256 100% Utuh & Asli!' : check.reason,
        ),
      ),
    );
  }

  void _showDetail(AuditLogEntry entry) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(entry.action),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('Operator: ${entry.operatorNama}'),
              Text('Waktu UTC: ${entry.createdAt}'),
              const SizedBox(height: 8),
              const Text(
                'Hash Sebelumnya:',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
              SelectableText(
                entry.prevHash,
                style: const TextStyle(fontSize: 11),
              ),
              const SizedBox(height: 6),
              const Text(
                'Entry Hash SHA-256:',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
              SelectableText(
                entry.entryHash,
                style: const TextStyle(fontSize: 11),
              ),
              const SizedBox(height: 8),
              const Text(
                'Payload JSON:',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
              SelectableText(
                entry.payloadJson,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final check = _verification;
    final ok = check?.isValid ?? true;
    final statusColor = ok ? BonColors.income : BonColors.expense;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audit Log Anti-Manipulasi'),
        actions: <Widget>[
          IconButton(
            onPressed: _loading ? null : _loadLogs,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat Ulang',
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: BonColors.emeraldStart),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: <Widget>[
                BonCard(
                  borderColor: statusColor.withValues(alpha: 0.45),
                  color: statusColor.withValues(alpha: 0.08),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            ok
                                ? Icons.verified_user_rounded
                                : Icons.gpp_bad_rounded,
                            color: statusColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ok
                                  ? '100% Utuh & Asli ✓'
                                  : 'Terdeteksi Perubahan Rantai!',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        check?.reason ?? '',
                        style: const TextStyle(fontSize: 12, height: 1.4),
                      ),
                      if (check?.brokenRowId != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'ID Baris: ${check!.brokenRowId}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: BonColors.expense,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _verifying ? null : _runManualVerification,
                          icon: const Icon(Icons.shield_outlined, size: 18),
                          label: Text(
                            _verifying
                                ? 'Memeriksa...'
                                : 'Cek Integritas Rantai SHA-256',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Riwayat Jejak Perubahan (${_logs.length} terbaru)',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (_logs.isEmpty)
                  const BonCard(
                    child: Text('Belum ada catatan aktivitas tersimpan.'),
                  )
                else
                  ..._logs.map((entry) {
                    final localDate = DateTime.tryParse(entry.createdAt)?.toLocal();
                    final dateLabel = localDate != null
                        ? '${DateHelper.formatShortDate(DateHelper.toLocalDateKey(localDate))} '
                            '${DateHelper.formatTimeFromIso(entry.createdAt)}'
                        : entry.createdAt;
                    final shortHash = entry.entryHash.length > 14
                        ? '${entry.entryHash.substring(0, 14)}...'
                        : entry.entryHash;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: BonCard(
                        padding: EdgeInsets.zero,
                        child: Material(
                          type: MaterialType.transparency,
                          child: ListTile(
                            onTap: () => _showDetail(entry),
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: BonColors.emeraldStart.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.link_rounded,
                                color: BonColors.emeraldStart,
                                size: 19,
                              ),
                            ),
                            title: Text(
                              entry.action,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              '${entry.operatorNama} • $dateLabel\nSHA: $shortHash',
                              style: TextStyle(
                                fontSize: 11,
                                color: textSecondary,
                              ),
                            ),
                            isThreeLine: true,
                            trailing: const Icon(Icons.chevron_right_rounded),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
