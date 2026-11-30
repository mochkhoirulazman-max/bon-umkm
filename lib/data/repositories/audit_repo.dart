import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class AuditRepository {
  const AuditRepository();

  static const Uuid _uuid = Uuid();

  Future<void> appendLog(
    DatabaseExecutor txn, {
    String? businessId,
    required String action,
    required Map<String, dynamic> payload,
    String operatorNama = 'Pemilik',
  }) async {
    final latest = await txn.rawQuery(
      'SELECT entry_hash FROM audit_log ORDER BY created_at DESC, rowid DESC LIMIT 1',
    );
    final prevHash = latest.isNotEmpty
        ? (latest.first['entry_hash'] as String)
        : 'GENESIS';

    final createdAt = DateTime.now().toUtc().toIso8601String();
    final payloadJson = jsonEncode(payload);
    final raw = '$prevHash|$action|$payloadJson|$operatorNama|$createdAt';
    final entryHash = sha256.convert(utf8.encode(raw)).toString();

    await txn.insert('audit_log', <String, Object?>{
      'id': _uuid.v4(),
      'business_id': businessId,
      'prev_hash': prevHash,
      'entry_hash': entryHash,
      'action': action,
      'payload_json': payloadJson,
      'operator_nama': operatorNama,
      'created_at': createdAt,
    });
  }
}
