import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../database/app_database.dart';
import '../models/business.dart';
import 'audit_repo.dart';

class BusinessRepository {
  BusinessRepository(
    this._appDb, {
    AuditRepository auditRepo = const AuditRepository(),
  }) : _auditRepo = auditRepo;

  final AppDatabase _appDb;
  final AuditRepository _auditRepo;
  static const Uuid _uuid = Uuid();

  Future<Business> createBusinessWithDefaults({
    required String nama,
    required BusinessType jenisUsaha,
    int saldoAwalTunai = 0,
    String alamat = '',
    String noWa = '',
  }) async {
    if (nama.trim().isEmpty) {
      throw ArgumentError('Nama usaha tidak boleh kosong.');
    }
    if (saldoAwalTunai < 0) {
      throw ArgumentError('Saldo awal tidak boleh negatif.');
    }

    final db = await _appDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final businessId = _uuid.v4();

    final business = Business(
      id: businessId,
      nama: nama.trim(),
      jenisUsaha: jenisUsaha,
      alamat: alamat.trim(),
      noWa: noWa.trim(),
      createdAt: now,
    );

    await db.transaction((txn) async {
      await txn.insert('businesses', business.toMap());

      await txn.insert('wallets', <String, Object?>{
        'id': _uuid.v4(),
        'business_id': businessId,
        'nama': 'Laci Tunai',
        'tipe': 'TUNAI',
        'saldo_awal': saldoAwalTunai,
        'is_default': 1,
        'is_active': 1,
        'created_at': now,
      });

      final seeds = AppConstants.categoriesForBusinessType(jenisUsaha.code);
      for (final seed in seeds) {
        await txn.insert('categories', <String, Object?>{
          'id': _uuid.v4(),
          'business_id': businessId,
          'nama': seed.nama,
          'tipe': seed.tipe,
          'kelompok_akuntansi': seed.kelompokAkuntansi,
          'icon_code': seed.iconCode,
          'color_hex': seed.colorHex,
        });
      }

      await _auditRepo.appendLog(
        txn,
        businessId: businessId,
        action: 'CREATE_BUSINESS',
        payload: <String, dynamic>{
          'nama': business.nama,
          'jenis_usaha': jenisUsaha.code,
          'saldo_awal_tunai': saldoAwalTunai,
        },
      );
    });

    return business;
  }

  Future<List<Business>> getActiveBusinesses() async {
    final db = await _appDb.database;
    final rows = await db.query(
      'businesses',
      where: 'is_active = 1',
      orderBy: 'created_at ASC',
    );
    return rows.map(Business.fromMap).toList();
  }

  Future<void> updateBusinessProfile(
    Business business, {
    String operatorNama = 'Pemilik',
  }) async {
    if (business.nama.trim().isEmpty) {
      throw ArgumentError('Nama usaha tidak boleh kosong.');
    }
    final db = await _appDb.database;
    await db.transaction((txn) async {
      await txn.update(
        'businesses',
        business.toMap(),
        where: 'id = ?',
        whereArgs: <Object>[business.id],
      );
      await _auditRepo.appendLog(
        txn,
        businessId: business.id,
        action: 'UPDATE_BUSINESS',
        payload: <String, dynamic>{
          'nama': business.nama,
          'target_omzet_bulanan': business.targetOmzetBulanan,
          'tarif_pajak_persen': business.tarifPajakPersen,
        },
        operatorNama: operatorNama,
      );
    });
  }

  Future<List<CategoryModel>> getCategories(
    String businessId, {
    String? tipe,
  }) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'categories',
      where: tipe != null ? 'business_id = ? AND tipe = ?' : 'business_id = ?',
      whereArgs: tipe != null ? <Object>[businessId, tipe] : <Object>[businessId],
      orderBy: 'nama ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel> addCategory({
    required String businessId,
    required String nama,
    required String tipe,
    required AccountingGroup kelompokAkuntansi,
    int iconCode = 0xe59c,
    String colorHex = '#10B981',
  }) async {
    final db = await _appDb.database;
    final cat = CategoryModel(
      id: _uuid.v4(),
      businessId: businessId,
      nama: nama.trim(),
      tipe: tipe,
      kelompokAkuntansi: kelompokAkuntansi,
      iconCode: iconCode,
      colorHex: colorHex,
    );
    await db.insert('categories', cat.toMap());
    return cat;
  }

  Future<String?> getSetting(String key) async {
    final db = await _appDb.database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: <Object>[key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await _appDb.database;
    await db.insert(
      'app_settings',
      <String, Object?>{
        'key': key,
        'value': value,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
