import 'package:uuid/uuid.dart';

import '../../core/utils/date_helper.dart';
import '../database/app_database.dart';
import '../models/opname.dart';
import '../models/transaction.dart';

class RecurringRepository {
  RecurringRepository(this._appDb);

  final AppDatabase _appDb;
  static const Uuid _uuid = Uuid();

  Future<List<RecurringRule>> getRecurringRules(String businessId) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'recurring_rules',
      where: 'business_id = ?',
      whereArgs: <Object>[businessId],
      orderBy: 'is_active DESC, tanggal_berikutnya ASC',
    );
    return rows.map(RecurringRule.fromMap).toList();
  }

  Future<RecurringRule> createRecurringRule({
    required String businessId,
    required String walletId,
    String? categoryId,
    required String judul,
    required String tipe,
    required int nominal,
    required RecurringFrequency frekuensi,
    required String tanggalBerikutnya,
    String catatan = '',
  }) async {
    if (judul.trim().isEmpty) {
      throw ArgumentError('Judul jadwal rutin tidak boleh kosong.');
    }
    if (nominal <= 0) {
      throw ArgumentError('Nominal jadwal rutin harus lebih dari 0.');
    }
    final db = await _appDb.database;
    final rule = RecurringRule(
      id: _uuid.v4(),
      businessId: businessId,
      walletId: walletId,
      categoryId: categoryId,
      judul: judul.trim(),
      tipe: tipe,
      nominal: nominal,
      frekuensi: frekuensi,
      tanggalBerikutnya: tanggalBerikutnya,
      catatan: catatan.trim(),
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    await db.insert('recurring_rules', rule.toMap());
    return rule;
  }

  Future<void> toggleRecurringRule(String ruleId, bool isActive) async {
    final db = await _appDb.database;
    await db.update(
      'recurring_rules',
      <String, Object?>{'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object>[ruleId],
    );
  }

  Future<void> deleteRecurringRule(String ruleId) async {
    final db = await _appDb.database;
    await db.delete(
      'recurring_rules',
      where: 'id = ?',
      whereArgs: <Object>[ruleId],
    );
  }

  Future<BonTransaction> executeRecurringRule(
    String ruleId, {
    String operatorNama = 'Pemilik',
  }) async {
    final db = await _appDb.database;
    late BonTransaction createdTx;

    await db.transaction((txn) async {
      final rows = await txn.query(
        'recurring_rules',
        where: 'id = ?',
        whereArgs: <Object>[ruleId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw StateError('Jadwal rutin tidak ditemukan.');
      }

      final rule = RecurringRule.fromMap(rows.first);
      final txType = TransactionType.fromCode(rule.tipe);
      final now = DateTime.now();
      final today = DateHelper.toLocalDateKey(now);
      final nowIso = now.toUtc().toIso8601String();
      final note = rule.catatan.isEmpty
          ? '${rule.judul} (Rutin)'
          : '${rule.judul} • ${rule.catatan}';

      createdTx = BonTransaction(
        id: _uuid.v4(),
        businessId: rule.businessId,
        walletId: rule.walletId,
        categoryId: rule.categoryId,
        tipe: txType,
        nominalBruto: rule.nominal,
        biayaAdminMdr: 0,
        nominalBersih: rule.nominal,
        totalHpp: 0,
        tanggalLokal: today,
        waktuTransaksi: nowIso,
        catatan: note,
        operatorNama: operatorNama,
        isVoid: false,
      );

      final arah = (txType == TransactionType.masuk ||
              txType == TransactionType.modal)
          ? 'MASUK'
          : 'KELUAR';

      await txn.insert('transactions', createdTx.toMap());
      await txn.insert('wallet_mutations', <String, Object?>{
        'id': _uuid.v4(),
        'business_id': createdTx.businessId,
        'wallet_id': createdTx.walletId,
        'transaction_id': createdTx.id,
        'arah': arah,
        'nominal': createdTx.nominalBersih,
        'tanggal_lokal': createdTx.tanggalLokal,
        'keterangan': createdTx.catatan,
        'created_at': nowIso,
      });

      final nextDate = DateHelper.nextRecurringDate(
        rule.tanggalBerikutnya,
        rule.frekuensi,
      );
      await txn.update(
        'recurring_rules',
        <String, Object?>{'tanggal_berikutnya': nextDate},
        where: 'id = ?',
        whereArgs: <Object>[rule.id],
      );
    });

    return createdTx;
  }
}
