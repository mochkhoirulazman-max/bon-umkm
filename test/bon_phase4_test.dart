import 'dart:convert';

import 'package:bon_umkm/data/database/app_database.dart';
import 'package:bon_umkm/data/models/business.dart';
import 'package:bon_umkm/data/models/receipt.dart';
import 'package:bon_umkm/data/models/transaction.dart';
import 'package:bon_umkm/data/repositories/audit_repo.dart';
import 'package:bon_umkm/data/repositories/backup_repo.dart';
import 'package:bon_umkm/data/repositories/business_repo.dart';
import 'package:bon_umkm/data/repositories/transaction_repo.dart';
import 'package:bon_umkm/data/repositories/wallet_repo.dart';
import 'package:bon_umkm/services/app_lock_service.dart';
import 'package:bon_umkm/services/backup_crypto.dart';
import 'package:bon_umkm/services/backup_service.dart';
import 'package:bon_umkm/services/esc_pos_encoder.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({
  AppDatabase appDb,
  BusinessRepository bizRepo,
  WalletRepository walletRepo,
  TransactionRepository txRepo,
  AuditRepository auditRepo,
  BackupRepository backupRepo,
  BackupService backupService,
})> _openPhase4Env() async {
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabase.dbVersion,
      singleInstance: false,
      onConfigure: AppDatabase.onConfigure,
      onCreate: AppDatabase.onCreate,
      onUpgrade: AppDatabase.onUpgrade,
    ),
  );
  final appDb = AppDatabase.forTest(db);
  final backupRepo = BackupRepository(appDb);
  return (
    appDb: appDb,
    bizRepo: BusinessRepository(appDb),
    walletRepo: WalletRepository(appDb),
    txRepo: TransactionRepository(appDb),
    auditRepo: const AuditRepository(),
    backupRepo: backupRepo,
    backupService: BackupService(backupRepo),
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('Phase 4: ESC/POS, Security, Hash-Chained Audit & Encrypted Backup', () {
    test('EscPosEncoder encodes init bytes, 58mm/80mm widths, BON number & total', () {
      const data = ReceiptWithItems(
        receipt: Receipt(
          id: 'rec-1',
          nomorBon: 'BON-2026-0042',
          businessId: 'biz-1',
          subtotal: 45000,
          totalAkhir: 45000,
          dibayar: 45000,
          statusBayar: ReceiptPaymentStatus.lunas,
          createdAt: '2026-05-10T08:30:00.000Z',
        ),
        items: <ReceiptItem>[
          ReceiptItem(
            id: 'it-1',
            receiptId: 'rec-1',
            namaItem: 'Kopi Susu Gula Aren',
            qty: 3,
            hargaSatuan: 15000,
          ),
        ],
        contactName: 'Budi Santoso',
      );

      final bytes58 = EscPosEncoder.encodeReceipt(
        data: data,
        businessName: 'Kedai Nusantara',
        businessAddress: 'Jl. Merdeka No. 8',
        paperWidthMm: 58,
      );
      expect(bytes58.sublist(0, 2), equals(<int>[0x1B, 0x40]));
      final text58 = String.fromCharCodes(
        bytes58.where((b) => (b >= 0x20 && b <= 0x7E) || b == 0x0A),
      );
      expect(text58, contains('-' * 32));
      expect(text58, contains('Kedai Nusantara'));
      expect(text58, contains('BON-2026-0042'));
      expect(text58, contains('Kopi Susu Gula Aren'));
      expect(text58, contains('Rp 45.000'));

      final bytes80 = EscPosEncoder.encodeReceipt(
        data: data,
        businessName: 'Kedai Nusantara',
        paperWidthMm: 80,
      );
      expect(bytes80.sublist(0, 2), equals(<int>[0x1B, 0x40]));
      final text80 = String.fromCharCodes(
        bytes80.where((b) => (b >= 0x20 && b <= 0x7E) || b == 0x0A),
      );
      expect(text80, contains('-' * 48));

      final testBytes = EscPosEncoder.encodeTestPage(
        businessName: 'Kedai Nusantara',
        paperWidthMm: 58,
      );
      expect(testBytes.sublist(0, 2), equals(<int>[0x1B, 0x40]));
      final testText = String.fromCharCodes(
        testBytes.where((b) => (b >= 0x20 && b <= 0x7E) || b == 0x0A),
      );
      expect(testText, contains('TES PRINTER BON UMKM'));
    });

    test('AppLockService hashes PIN with 16-byte random salt & verifies cleanly', () {
      final salt1 = AppLockService.generateSalt(16);
      final salt2 = AppLockService.generateSalt(16);
      expect(salt1.length, 16);
      expect(salt2.length, 16);

      final hash1 = AppLockService.hashPin('2580', salt1);
      final hash2 = AppLockService.hashPin('2580', salt2);

      expect(hash1, isNot(equals(hash2)));
      expect(AppLockService.verifyPinHash('2580', hash1), isTrue);
      expect(AppLockService.verifyPinHash('2580', hash2), isTrue);
      expect(AppLockService.verifyPinHash('2581', hash1), isFalse);
      expect(AppLockService.verifyPinHash('999999', hash1), isFalse);
    });

    test('.bonbak AES-256-GCM via compute() passes round-trip and rejects wrong key or 1-byte tamper', () async {
      final env = await _openPhase4Env();
      addTearDown(env.appDb.close);

      await env.bizRepo.createBusinessWithDefaults(
        nama: 'Warung Berkah',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 250000,
      );

      final encrypted = await env.backupService.createEncryptedBackupBytes(
        'SandiRahasia99',
      );
      final plainJson = await compute(decryptBonbakInIsolate, <String, dynamic>{
        'bytes': encrypted,
        'password': 'SandiRahasia99',
      });
      final decoded = jsonDecode(plainJson) as Map<String, dynamic>;
      final tables = decoded['tables'] as Map<String, dynamic>;
      expect((tables['businesses'] as List<dynamic>).length, 1);

      await expectLater(
        compute(decryptBonbakInIsolate, <String, dynamic>{
          'bytes': encrypted,
          'password': 'SandiSalah',
        }),
        throwsA(isA<FormatException>()),
      );

      // Flip 1 byte inside ciphertext portion of the envelope.
      const headerLen = 'BONBAK1\n'.length;
      final envMap = jsonDecode(utf8.decode(encrypted.sublist(headerLen)))
          as Map<String, dynamic>;
      final ctBytes = base64Decode(envMap['ct'] as String);
      ctBytes[0] = ctBytes[0] ^ 0xFF;
      envMap['ct'] = base64Encode(ctBytes);
      final tamperedBytes = Uint8List.fromList(<int>[
        ...utf8.encode('BONBAK1\n'),
        ...utf8.encode(jsonEncode(envMap)),
      ]);

      await expectLater(
        compute(decryptBonbakInIsolate, <String, dynamic>{
          'bytes': tamperedBytes,
          'password': 'SandiRahasia99',
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('AuditRepository.verifyChainIntegrity detects single-row tampering', () async {
      final env = await _openPhase4Env();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Toko Jujur',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 100000,
      );
      final wallet =
          (await env.walletRepo.getWalletsWithBalances(biz.id)).first;
      final cat = (await env.bizRepo.getCategories(biz.id, tipe: 'MASUK')).first;

      final tx = await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: wallet.id,
        categoryId: cat.id,
        tipe: TransactionType.masuk,
        nominalBruto: 50000,
        tanggalLokal: '2026-05-10',
        catatan: 'Penjualan pagi',
      );
      await env.txRepo.editTransaction(
        transactionId: tx.id,
        newWalletId: wallet.id,
        newCategoryId: cat.id,
        newNominalBruto: 60000,
        newTanggalLokal: '2026-05-10',
        newCatatan: 'Penjualan pagi dikoreksi',
      );

      final cleanCheck = await env.auditRepo.verifyChainIntegrity(env.appDb);
      expect(cleanCheck.isValid, isTrue);
      expect(cleanCheck.totalEntries, greaterThanOrEqualTo(2));

      final db = await env.appDb.database;
      await db.rawUpdate(
        "UPDATE audit_log SET payload_json = '{\"tampered\":true}' "
        'WHERE id = (SELECT id FROM audit_log ORDER BY created_at ASC, rowid ASC LIMIT 1)',
      );

      final tamperedCheck = await env.auditRepo.verifyChainIntegrity(env.appDb);
      expect(tamperedCheck.isValid, isFalse);
      expect(tamperedCheck.brokenIndex, 0);
      expect(tamperedCheck.brokenRowId, isNotNull);
    });

    test('Anti-Tamper Restore preserves device license keys & sticky has_used_trial', () async {
      final sourceEnv = await _openPhase4Env();
      addTearDown(sourceEnv.appDb.close);

      await sourceEnv.bizRepo.createBusinessWithDefaults(
        nama: 'Warung Sumber',
        jenisUsaha: BusinessType.kulinerPkl,
        saldoAwalTunai: 300000,
      );
      // Craft tampered license settings inside source backup snapshot
      await sourceEnv.bizRepo.setSetting('is_pro', '1');
      await sourceEnv.bizRepo.setSetting('pro_plan', 'LIFETIME_HACK');
      await sourceEnv.bizRepo.setSetting('has_used_trial', '0');
      await sourceEnv.bizRepo.setSetting('license_code', 'FAKE-CODE-123');
      await sourceEnv.bizRepo.setSetting('device_id', 'FAKE-DEVICE');
      await sourceEnv.bizRepo.setSetting('last_known_timestamp', '9999999999');
      await sourceEnv.bizRepo.setSetting('theme_mode', 'dark');

      final forgedBackupBytes =
          await sourceEnv.backupService.createEncryptedBackupBytes('PassTest1');

      // Target device already used trial and is NOT PRO.
      final targetEnv = await _openPhase4Env();
      addTearDown(targetEnv.appDb.close);
      await targetEnv.bizRepo.createBusinessWithDefaults(
        nama: 'Warung Asli Perangkat',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 150000,
      );
      await targetEnv.bizRepo.setSetting('is_pro', '0');
      await targetEnv.bizRepo.setSetting('has_used_trial', '1');
      await targetEnv.bizRepo.setSetting('device_id', 'REAL-DEVICE-XYZ');

      await targetEnv.backupService.restoreFromEncryptedBytes(
        forgedBackupBytes,
        'PassTest1',
      );

      // License keys protected & sticky trial preserved; business data & theme restored.
      expect(await targetEnv.bizRepo.getSetting('is_pro'), '0');
      expect(await targetEnv.bizRepo.getSetting('has_used_trial'), '1');
      expect(await targetEnv.bizRepo.getSetting('license_code'), isNull);
      expect(await targetEnv.bizRepo.getSetting('pro_plan'), isNull);
      expect(await targetEnv.bizRepo.getSetting('device_id'), 'REAL-DEVICE-XYZ');
      expect(await targetEnv.bizRepo.getSetting('last_known_timestamp'), isNull);
      expect(await targetEnv.bizRepo.getSetting('theme_mode'), 'dark');

      final restoredBusinesses = await targetEnv.bizRepo.getActiveBusinesses();
      expect(restoredBusinesses.length, 1);
      expect(restoredBusinesses.first.nama, 'Warung Sumber');

      final postRestoreAudit =
          await targetEnv.auditRepo.verifyChainIntegrity(targetEnv.appDb);
      expect(postRestoreAudit.isValid, isTrue);

      // Tampered audit_log inside backup is rejected BEFORE overwriting live DB.
      final snapshot = await sourceEnv.backupRepo.exportDatabaseSnapshot();
      final tables = snapshot['tables'] as Map<String, dynamic>;
      final auditRows = (tables['audit_log'] as List<dynamic>)
          .cast<Map<String, Object?>>();
      auditRows.first['payload_json'] = '{"forged":1}';
      final badBytes = await compute(encryptBonbakInIsolate, <String, dynamic>{
        'jsonString': jsonEncode(snapshot),
        'password': 'PassTest1',
      });

      await expectLater(
        targetEnv.backupService.restoreFromEncryptedBytes(badBytes, 'PassTest1'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
