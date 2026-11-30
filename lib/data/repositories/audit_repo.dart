import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    this.businessId,
    required this.prevHash,
    required this.entryHash,
    required this.action,
    required this.payloadJson,
    required this.operatorNama,
    required this.createdAt,
  });

  final String id;
  final String? businessId;
  final String prevHash;
  final String entryHash;
  final String action;
  final String payloadJson;
  final String operatorNama;
  final String createdAt;

  factory AuditLogEntry.fromMap(Map<String, Object?> map) {
    return AuditLogEntry(
      id: map['id'] as String,
      businessId: map['business_id'] as String?,
      prevHash: map['prev_hash'] as String,
      entryHash: map['entry_hash'] as String,
      action: map['action'] as String,
      payloadJson: map['payload_json'] as String,
      operatorNama: (map['operator_nama'] as String?) ?? 'Pemilik',
      createdAt: map['created_at'] as String,
    );
  }
}

class AuditVerificationResult {
  const AuditVerificationResult({
    required this.isValid,
    required this.totalEntries,
    this.brokenIndex,
    this.brokenRowId,
    this.reason = '',
  });

  final bool isValid;
  final int totalEntries;
  final int? brokenIndex;
  final String? brokenRowId;
  final String reason;
}

class AuditRepository {
  const AuditRepository();

  static const Uuid _uuid = Uuid();

  static String computeEntryHash({
    required String prevHash,
    required String action,
    required String payloadJson,
    required String operatorNama,
    required String createdAt,
  }) {
    final raw = '$prevHash|$action|$payloadJson|$operatorNama|$createdAt';
    return sha256.convert(utf8.encode(raw)).toString();
  }

  static AuditVerificationResult verifyRows(List<Map<String, Object?>> rows) {
    var expectedPrevHash = 'GENESIS';
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final id = (row['id'] ?? '').toString();
      final prevHash = (row['prev_hash'] ?? '').toString();
      final entryHash = (row['entry_hash'] ?? '').toString();
      final action = (row['action'] ?? '').toString();
      final payloadJson = (row['payload_json'] ?? '').toString();
      final operatorNama = (row['operator_nama'] ?? 'Pemilik').toString();
      final createdAt = (row['created_at'] ?? '').toString();

      if (prevHash != expectedPrevHash) {
        return AuditVerificationResult(
          isValid: false,
          totalEntries: rows.length,
          brokenIndex: i,
          brokenRowId: id,
          reason:
              'Rantai prev_hash terputus pada baris ke-${i + 1} (ditemukan mutasi/penghapusan riwayat).',
        );
      }

      final recomputed = computeEntryHash(
        prevHash: prevHash,
        action: action,
        payloadJson: payloadJson,
        operatorNama: operatorNama,
        createdAt: createdAt,
      );
      if (entryHash != recomputed) {
        return AuditVerificationResult(
          isValid: false,
          totalEntries: rows.length,
          brokenIndex: i,
          brokenRowId: id,
          reason:
              'Hash SHA-256 tidak cocok pada baris ke-${i + 1} ($action): isi catatan telah dimodifikasi.',
        );
      }
      expectedPrevHash = entryHash;
    }

    return AuditVerificationResult(
      isValid: true,
      totalEntries: rows.length,
      reason: rows.isEmpty
          ? 'Belum ada catatan audit, rantai siap.'
          : '100% Utuh & Asli (${rows.length} catatan terverifikasi).',
    );
  }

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
    final entryHash = computeEntryHash(
      prevHash: prevHash,
      action: action,
      payloadJson: payloadJson,
      operatorNama: operatorNama,
      createdAt: createdAt,
    );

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

  Future<List<AuditLogEntry>> getAuditLogs(
    AppDatabase appDb, {
    String? businessId,
    int limit = 200,
  }) async {
    final db = await appDb.database;
    final rows = await db.query(
      'audit_log',
      where: businessId != null ? 'business_id = ?' : null,
      whereArgs: businessId != null ? <Object>[businessId] : null,
      orderBy: 'created_at DESC, rowid DESC',
      limit: limit,
    );
    return rows.map(AuditLogEntry.fromMap).toList();
  }

  Future<AuditVerificationResult> verifyChainIntegrity(
    AppDatabase appDb,
  ) async {
    final db = await appDb.database;
    final rows = await db.rawQuery(
      'SELECT id, business_id, prev_hash, entry_hash, action, payload_json, '
      'operator_nama, created_at FROM audit_log ORDER BY created_at ASC, rowid ASC',
    );
    return verifyRows(rows);
  }
}
