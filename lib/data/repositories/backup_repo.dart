import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import 'audit_repo.dart';

class BackupRepository {
  BackupRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo;

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;

  static const Set<String> protectedSettingKeys = <String>{
    'is_pro',
    'pro_plan',
    'has_used_trial',
    'trial_started_at',
    'trial_expires_at',
    'license_code',
    'device_id',
    'last_known_timestamp',
    'is_revoked',
    'pro_expires_at',
  };

  static const Set<String> protectedLicenseKeys = protectedSettingKeys;

  static const List<String> exportTables = <String>[
    'businesses',
    'wallets',
    'categories',
    'contacts',
    'products',
    'transactions',
    'wallet_mutations',
    'debts',
    'debt_payments',
    'receipts',
    'receipt_items',
    'cash_opnames',
    'recurring_rules',
    'app_settings',
    'audit_log',
  ];

  static const List<String> deleteOrder = <String>[
    'debt_payments',
    'debts',
    'receipt_items',
    'receipts',
    'wallet_mutations',
    'cash_opnames',
    'recurring_rules',
    'transactions',
    'products',
    'contacts',
    'categories',
    'wallets',
    'businesses',
    'audit_log',
    'app_settings',
  ];

  Future<Map<String, dynamic>> exportDatabaseSnapshot() async {
    final db = await _appDb.database;
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in exportTables) {
      final rows = await db.query(
        table,
        orderBy: table == 'audit_log' ? 'created_at ASC, rowid ASC' : null,
      );
      tables[table] = rows
          .map((row) => Map<String, Object?>.from(row))
          .toList();
    }
    return <String, dynamic>{
      'schema_version': AppDatabase.dbVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'tables': tables,
    };
  }

  Future<void> restoreDatabaseSnapshot(
    Map<String, dynamic> snapshot, {
    String operatorNama = 'Pemilik',
  }) async {
    final rawTables = snapshot['tables'];
    if (rawTables is! Map) {
      throw const FormatException('Struktur file backup tidak valid.');
    }

    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in exportTables) {
      final list = rawTables[table];
      if (list is List) {
        tables[table] = list
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (item) => item.map<String, Object?>(
                (k, v) => MapEntry<String, Object?>(k.toString(), v),
              ),
            )
            .toList();
      } else {
        tables[table] = <Map<String, Object?>>[];
      }
    }

    // Verify audit_log chain BEFORE overwriting any live database data.
    final auditRows = tables['audit_log'] ?? const <Map<String, Object?>>[];
    final auditCheck = AuditRepository.verifyRows(auditRows);
    if (!auditCheck.isValid) {
      throw FormatException(
        'Backup ditolak: integritas audit_log tidak valid (${auditCheck.reason}).',
      );
    }

    final db = await _appDb.database;
    await db.transaction((txn) async {
      // 1. Preserve current device license & sticky trial flags.
      final existingSettings = await txn.query('app_settings');
      final preservedProtected = <String, Map<String, Object?>>{};
      for (final row in existingSettings) {
        final key = (row['key'] ?? '').toString().trim();
        if (protectedSettingKeys.contains(key)) {
          preservedProtected[key] = Map<String, Object?>.from(row);
        }
      }

      // Sticky has_used_trial: once used on device OR backup, never reset to false.
      var stickyTrialUsed =
          _isTruthy(preservedProtected['has_used_trial']?['value']);
      final backupSettings =
          tables['app_settings'] ?? const <Map<String, Object?>>[];
      for (final row in backupSettings) {
        if (row['key'] == 'has_used_trial' && _isTruthy(row['value'])) {
          stickyTrialUsed = true;
        }
      }

      // 2. Wipe existing tables in child-to-parent FK order.
      for (final table in deleteOrder) {
        await txn.delete(table);
      }

      // 3. Insert backup rows in parent-to-child FK order.
      for (final table in exportTables) {
        final rows = tables[table] ?? const <Map<String, Object?>>[];
        for (final row in rows) {
          if (table == 'app_settings') {
            final key = (row['key'] ?? '').toString().trim();
            if (protectedSettingKeys.contains(key)) {
              continue;
            }
          }
          await txn.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      // 4. Re-apply device license keys + sticky trial state.
      for (final row in preservedProtected.values) {
        await txn.insert(
          'app_settings',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (stickyTrialUsed) {
        await txn.insert(
          'app_settings',
          <String, Object?>{
            'key': 'has_used_trial',
            'value': '1',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // 5. Append RESTORE_BACKUP event continuing the restored audit chain.
      await _auditRepo.appendLog(
        txn,
        action: 'RESTORE_BACKUP',
        payload: <String, dynamic>{
          'exported_at': snapshot['exported_at']?.toString() ?? '',
          'schema_version': snapshot['schema_version'],
        },
        operatorNama: operatorNama,
      );
    });
  }

  static bool _isTruthy(Object? val) {
    final s = val?.toString().trim().toLowerCase() ?? '';
    return s == '1' || s == 'true';
  }
}
