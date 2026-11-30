import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../models/contact.dart';
import 'audit_repo.dart';

class ContactRepository {
  ContactRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo;

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  static const Uuid _uuid = Uuid();

  Future<List<ContactWithBalance>> getContacts(
    String businessId, {
    ContactType? tipe,
    bool includeArchived = false,
  }) async {
    final db = await _appDb.database;
    final whereParts = <String>['c.business_id = ?'];
    final args = <Object>[businessId];

    if (!includeArchived) {
      whereParts.add('c.is_active = 1');
    }
    if (tipe != null) {
      whereParts.add('(c.tipe = ? OR c.tipe = ?)');
      args.add(tipe.code);
      args.add(ContactType.keduanya.code);
    }

    final rows = await db.rawQuery(
      '''
      SELECT
        c.*,
        COALESCE(SUM(
          CASE
            WHEN d.is_void = 0 AND d.jenis = 'PIUTANG' AND d.status != 'LUNAS'
            THEN (d.nominal_pokok - d.nominal_terbayar)
            ELSE 0
          END
        ), 0) AS sisa_piutang,
        COALESCE(SUM(
          CASE
            WHEN d.is_void = 0 AND d.jenis = 'UTANG' AND d.status != 'LUNAS'
            THEN (d.nominal_pokok - d.nominal_terbayar)
            ELSE 0
          END
        ), 0) AS sisa_utang
      FROM contacts c
      LEFT JOIN debts d ON d.contact_id = c.id
      WHERE ${whereParts.join(' AND ')}
      GROUP BY c.id
      ORDER BY c.nama ASC
      ''',
      args,
    );

    return rows.map((row) {
      return ContactWithBalance(
        contact: Contact.fromMap(row),
        sisaPiutang: (row['sisa_piutang'] as int?) ?? 0,
        sisaUtang: (row['sisa_utang'] as int?) ?? 0,
      );
    }).toList();
  }

  Future<Contact> createContact({
    required String businessId,
    required String nama,
    String noWa = '',
    ContactType tipe = ContactType.pelanggan,
    String catatan = '',
  }) async {
    if (nama.trim().isEmpty) {
      throw ArgumentError('Nama kontak tidak boleh kosong.');
    }
    final db = await _appDb.database;
    final contact = Contact(
      id: _uuid.v4(),
      businessId: businessId,
      nama: nama.trim(),
      noWa: noWa.trim(),
      tipe: tipe,
      catatan: catatan.trim(),
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    await db.insert('contacts', contact.toMap());
    return contact;
  }

  Future<void> updateContact(Contact contact) async {
    if (contact.nama.trim().isEmpty) {
      throw ArgumentError('Nama kontak tidak boleh kosong.');
    }
    final db = await _appDb.database;
    await db.update(
      'contacts',
      contact.toMap(),
      where: 'id = ?',
      whereArgs: <Object>[contact.id],
    );
  }

  Future<void> archiveContact(
    String contactId, {
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'contacts',
        where: 'id = ?',
        whereArgs: <Object>[contactId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final businessId = rows.first['business_id'] as String;

      await txn.update(
        'contacts',
        <String, Object?>{'is_active': 0},
        where: 'id = ?',
        whereArgs: <Object>[contactId],
      );

      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'ARCHIVE_CONTACT',
        payload: <String, dynamic>{
          'contact_id': contactId,
          'nama': rows.first['nama'],
        },
        operatorNama: operatorNama,
      );
    });
  }

  /// Force-deletes or permanently deactivates a contact cleanly while
  /// preserving FK integrity and writing an explicit audit_log entry.
  Future<void> forceDeleteContact(
    String contactId, {
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'contacts',
        where: 'id = ?',
        whereArgs: <Object>[contactId],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final contact = Contact.fromMap(rows.first);

      // Void all non-void debts linked to this contact without deleting tx ledger
      final activeDebts = await txn.query(
        'debts',
        where: 'contact_id = ? AND is_void = 0',
        whereArgs: <Object>[contactId],
      );
      var voidedRemainder = 0;
      for (final d in activeDebts) {
        final pokok = (d['nominal_pokok'] as int?) ?? 0;
        final paid = (d['nominal_terbayar'] as int?) ?? 0;
        voidedRemainder += (pokok - paid).clamp(0, pokok);
      }

      await txn.update(
        'debts',
        <String, Object?>{'is_void': 1},
        where: 'contact_id = ? AND is_void = 0',
        whereArgs: <Object>[contactId],
      );

      // Unlink receipts pointing to this contact so FK never blocks
      await txn.update(
        'receipts',
        <String, Object?>{'contact_id': null},
        where: 'contact_id = ?',
        whereArgs: <Object>[contactId],
      );

      // Check if any debt rows still reference this contact
      final debtCountRes = await txn.rawQuery(
        'SELECT COUNT(*) AS cnt FROM debts WHERE contact_id = ?',
        <Object>[contactId],
      );
      final hasDebtHistory =
          ((Sqflite.firstIntValue(debtCountRes)) ?? 0) > 0;

      if (!hasDebtHistory) {
        await txn.delete(
          'contacts',
          where: 'id = ?',
          whereArgs: <Object>[contactId],
        );
      } else {
        await txn.update(
          'contacts',
          <String, Object?>{'is_active': 0, 'catatan': '[Dihapus Permanen]'},
          where: 'id = ?',
          whereArgs: <Object>[contactId],
        );
      }

      await _auditRepo.appendLog(
        txn,
        businessId: contact.businessId,
        action: 'FORCE_DELETE_CONTACT',
        payload: <String, dynamic>{
          'contact_id': contactId,
          'nama': contact.nama,
          'voided_sisa_kasbon': voidedRemainder,
          'hard_deleted': !hasDebtHistory,
        },
        operatorNama: operatorNama,
      );
    });
  }
}
