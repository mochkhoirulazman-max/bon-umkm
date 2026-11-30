import 'package:bon_umkm/core/utils/math_evaluator.dart';
import 'package:bon_umkm/data/database/app_database.dart';
import 'package:bon_umkm/data/models/business.dart';
import 'package:bon_umkm/data/models/transaction.dart';
import 'package:bon_umkm/data/models/wallet.dart';
import 'package:bon_umkm/data/repositories/business_repo.dart';
import 'package:bon_umkm/data/repositories/opname_repo.dart';
import 'package:bon_umkm/data/repositories/recurring_repo.dart';
import 'package:bon_umkm/data/repositories/transaction_repo.dart';
import 'package:bon_umkm/data/repositories/wallet_repo.dart';
import 'package:bon_umkm/providers/cashbook_provider.dart';
import 'package:bon_umkm/providers/undo_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({
  AppDatabase appDb,
  BusinessRepository bizRepo,
  WalletRepository walletRepo,
  OpnameRepository opnameRepo,
  RecurringRepository recurringRepo,
  TransactionRepository txRepo,
})> _openFreshTestEnv() async {
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabase.dbVersion,
      onConfigure: AppDatabase.onConfigure,
      onCreate: AppDatabase.onCreate,
    ),
  );
  final appDb = AppDatabase.forTest(db);
  return (
    appDb: appDb,
    bizRepo: BusinessRepository(appDb),
    walletRepo: WalletRepository(appDb),
    opnameRepo: OpnameRepository(appDb),
    recurringRepo: RecurringRepository(appDb),
    txRepo: TransactionRepository(appDb),
  );
}

Future<void> _expectZeroDiscrepancy(
  WalletRepository walletRepo,
  String businessId,
) async {
  final totalKas = await walletRepo.getTotalKas(businessId);
  final totalMutasi = await walletRepo.getTotalMutasiCheck(businessId);
  expect(totalKas, equals(totalMutasi));
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('MathEvaluator', () {
    test('evaluates calculator numpad expressions accurately', () {
      expect(MathEvaluator.evaluateToInt('15000+5000'), 20000);
      expect(MathEvaluator.evaluateToInt('3x12000'), 36000);
      expect(MathEvaluator.evaluateToInt('3×12000+4000'), 40000);
      expect(MathEvaluator.evaluateToInt('100000-25000x2'), 50000);
      expect(MathEvaluator.evaluateToInt('50000/2'), 25000);
      expect(MathEvaluator.evaluateToInt('100000÷4'), 25000);
      expect(MathEvaluator.evaluateToInt('15000+'), 15000);
      expect(MathEvaluator.evaluateToInt(''), 0);
      expect(MathEvaluator.evaluateToInt('10000/0'), isNull);
    });
  });

  group('BON 0-Discrepancy Accounting Invariants', () {
    test('PRAGMA foreign_keys is ON and onboarding seeds defaults', () async {
      final env = await _openFreshTestEnv();
      addTearDown(env.appDb.close);

      final db = await env.appDb.database;
      final fk = await db.rawQuery('PRAGMA foreign_keys');
      expect(fk.first.values.first, 1);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Warung Maju',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 250000,
      );

      final wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.length, 1);
      expect(wallets.first.nama, 'Laci Tunai');
      expect(wallets.first.saldoAkhir, 250000);

      final cats = await env.bizRepo.getCategories(biz.id);
      expect(cats.isNotEmpty, isTrue);

      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
    });

    test('MASUK with MDR, KELUAR HPP/Operasional, PRIVE, MODAL & TRANSFER', () async {
      final env = await _openFreshTestEnv();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Kedai Kopi',
        jenisUsaha: BusinessType.kulinerPkl,
        saldoAwalTunai: 100000,
      );
      final tunai = (await env.walletRepo.getWalletsWithBalances(biz.id)).first;
      final qris = await env.walletRepo.createWallet(
        businessId: biz.id,
        nama: 'QRIS DANA',
        tipe: WalletType.ewallet,
        saldoAwal: 50000,
      );

      final cats = await env.bizRepo.getCategories(biz.id);
      final catOmzet = cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.omzet);
      final catHpp = cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.hpp);
      final catOps = cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.operasional);
      final catPrive = cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.prive);
      final catModal = cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.modal);

      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: qris.id,
        categoryId: catOmzet.id,
        tipe: TransactionType.masuk,
        nominalBruto: 100000,
        biayaAdminMdr: 700,
        tanggalLokal: '2026-11-30',
        catatan: 'Order QRIS',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catHpp.id,
        tipe: TransactionType.keluar,
        nominalBruto: 30000,
        tanggalLokal: '2026-11-30',
        catatan: 'Beli bahan baku',
      );
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catOps.id,
        tipe: TransactionType.keluar,
        nominalBruto: 10000,
        tanggalLokal: '2026-11-30',
        catatan: 'Listrik',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      final summaryBeforeNonOp = await env.txRepo.getPeriodSummary(biz.id);
      expect(summaryBeforeNonOp.omzetBruto, 100000);
      expect(summaryBeforeNonOp.totalMdr, 700);
      expect(summaryBeforeNonOp.omzetBersih, 99300);
      expect(summaryBeforeNonOp.labaKotor, 69300);
      expect(summaryBeforeNonOp.labaBersih, 59300);

      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catPrive.id,
        tipe: TransactionType.prive,
        nominalBruto: 20000,
        tanggalLokal: '2026-11-30',
        catatan: 'Jajan anak',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      final afterPrive = await env.txRepo.getPeriodSummary(biz.id);
      expect(afterPrive.labaBersih, summaryBeforeNonOp.labaBersih);
      expect(afterPrive.totalPrive, 20000);

      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catModal.id,
        tipe: TransactionType.modal,
        nominalBruto: 50000,
        tanggalLokal: '2026-11-30',
        catatan: 'Tambah modal laci',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      final afterModal = await env.txRepo.getPeriodSummary(biz.id);
      expect(afterModal.labaBersih, summaryBeforeNonOp.labaBersih);
      expect(afterModal.totalModal, 50000);

      final transferTxId = await env.walletRepo.transferWallet(
        businessId: biz.id,
        sourceWalletId: qris.id,
        targetWalletId: tunai.id,
        nominal: 80000,
        biayaAdmin: 2500,
        tanggalLokal: '2026-11-30',
        catatan: 'Cairkan QRIS',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      final afterTransfer = await env.txRepo.getPeriodSummary(biz.id);
      expect(afterTransfer.labaBersih, summaryBeforeNonOp.labaBersih);

      final walletsNow = await env.walletRepo.getWalletsWithBalances(biz.id);
      final tunaiBal = walletsNow.firstWhere((w) => w.id == tunai.id).saldoAkhir;
      final qrisBal = walletsNow.firstWhere((w) => w.id == qris.id).saldoAkhir;
      expect(tunaiBal, 170000);
      expect(qrisBal, 66800);

      final voided = await env.txRepo.voidTransaction(transferTxId);
      expect(voided, isTrue);
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      final walletsAfterVoid = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(walletsAfterVoid.firstWhere((w) => w.id == tunai.id).saldoAkhir, 90000);
      expect(walletsAfterVoid.firstWhere((w) => w.id == qris.id).saldoAkhir, 149300);
    });

    test('Edit & Void transactions keep TotalKas == TotalMutasi and enforce guards', () async {
      final env = await _openFreshTestEnv();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Toko Jaya',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 100000,
      );
      final w1 = (await env.walletRepo.getWalletsWithBalances(biz.id)).first;
      final w2 = await env.walletRepo.createWallet(
        businessId: biz.id,
        nama: 'BCA Usaha',
        tipe: WalletType.bank,
        saldoAwal: 200000,
      );

      final tx = await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: w1.id,
        tipe: TransactionType.masuk,
        nominalBruto: 50000,
        tanggalLokal: '2026-11-30',
        catatan: 'Awal',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      await env.txRepo.editTransaction(
        transactionId: tx.id,
        newWalletId: w1.id,
        newNominalBruto: 80000,
        newBiayaAdminMdr: 1000,
        newTanggalLokal: '2026-11-30',
        newCatatan: 'Edit naik',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      var list = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(list.firstWhere((w) => w.id == w1.id).saldoAkhir, 179000);

      await env.txRepo.editTransaction(
        transactionId: tx.id,
        newWalletId: w2.id,
        newNominalBruto: 40000,
        newBiayaAdminMdr: 0,
        newTanggalLokal: '2026-11-30',
        newCatatan: 'Pindah ke bank',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      list = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(list.firstWhere((w) => w.id == w1.id).saldoAkhir, 100000);
      expect(list.firstWhere((w) => w.id == w2.id).saldoAkhir, 240000);

      await expectLater(
        env.txRepo.editTransaction(
          transactionId: tx.id,
          newWalletId: w2.id,
          newNominalBruto: 0,
          newTanggalLokal: '2026-11-30',
          newCatatan: 'Invalid',
        ),
        throwsArgumentError,
      );

      await env.txRepo.voidTransaction(tx.id);
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      list = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(list.firstWhere((w) => w.id == w2.id).saldoAkhir, 200000);

      await expectLater(
        env.txRepo.editTransaction(
          transactionId: tx.id,
          newWalletId: w2.id,
          newNominalBruto: 10000,
          newTanggalLokal: '2026-11-30',
          newCatatan: 'Should fail',
        ),
        throwsStateError,
      );
    });

    test('Cash Opname surplus & deficit adjustments reconcile 0-discrepancy', () async {
      final env = await _openFreshTestEnv();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Toko Opname',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 120000,
      );
      final tunai = (await env.walletRepo.getWalletsWithBalances(biz.id)).first;

      final surplus = await env.opnameRepo.saveCashOpname(
        businessId: biz.id,
        walletId: tunai.id,
        tanggalLokal: '2026-11-30',
        counts: const <int, int>{100000: 1, 10000: 3},
        createAdjustment: true,
      );
      expect(surplus.selisih, 10000);
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      var wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.first.saldoAkhir, 130000);

      final deficit = await env.opnameRepo.saveCashOpname(
        businessId: biz.id,
        walletId: tunai.id,
        tanggalLokal: '2026-11-30',
        counts: const <int, int>{100000: 1, 20000: 1},
        createAdjustment: true,
      );
      expect(deficit.selisih, -10000);
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.first.saldoAkhir, 120000);
    });

    test('UndoController timer ticks without notifying CashbookProvider', () async {
      final env = await _openFreshTestEnv();
      addTearDown(env.appDb.close);

      final undoController = UndoController();
      addTearDown(undoController.dispose);

      final cashbook = CashbookProvider(
        txRepo: env.txRepo,
        walletRepo: env.walletRepo,
        opnameRepo: env.opnameRepo,
        recurringRepo: env.recurringRepo,
        undoController: undoController,
      );
      addTearDown(cashbook.dispose);

      var cashbookNotifications = 0;
      cashbook.addListener(() => cashbookNotifications++);

      var undoTicks = 0;
      undoController.state.addListener(() => undoTicks++);

      undoController.show(
        transactionId: 'tx-1',
        message: 'Tersimpan',
        onUndo: (_) async {},
        seconds: 2,
      );

      await Future<void>.delayed(const Duration(milliseconds: 1200));

      expect(undoTicks, greaterThanOrEqualTo(2));
      expect(cashbookNotifications, 0);
    });
  });
}
