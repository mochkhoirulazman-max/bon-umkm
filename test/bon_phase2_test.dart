import 'package:bon_umkm/core/utils/date_helper.dart';
import 'package:bon_umkm/data/database/app_database.dart';
import 'package:bon_umkm/data/models/business.dart';
import 'package:bon_umkm/data/models/contact.dart';
import 'package:bon_umkm/data/models/debt.dart';
import 'package:bon_umkm/data/models/receipt.dart';
import 'package:bon_umkm/data/repositories/business_repo.dart';
import 'package:bon_umkm/data/repositories/contact_repo.dart';
import 'package:bon_umkm/data/repositories/debt_repo.dart';
import 'package:bon_umkm/data/repositories/opname_repo.dart';
import 'package:bon_umkm/data/repositories/product_repo.dart';
import 'package:bon_umkm/data/repositories/receipt_repo.dart';
import 'package:bon_umkm/data/repositories/recurring_repo.dart';
import 'package:bon_umkm/data/repositories/transaction_repo.dart';
import 'package:bon_umkm/data/repositories/wallet_repo.dart';
import 'package:bon_umkm/providers/cashbook_provider.dart';
import 'package:bon_umkm/providers/debt_provider.dart';
import 'package:bon_umkm/providers/product_receipt_provider.dart';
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
  ContactRepository contactRepo,
  DebtRepository debtRepo,
  ProductRepository productRepo,
  ReceiptRepository receiptRepo,
})> _openPhase2TestEnv() async {
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: AppDatabase.dbVersion,
      onConfigure: AppDatabase.onConfigure,
      onCreate: AppDatabase.onCreate,
      onUpgrade: AppDatabase.onUpgrade,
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
    contactRepo: ContactRepository(appDb),
    debtRepo: DebtRepository(appDb),
    productRepo: ProductRepository(appDb),
    receiptRepo: ReceiptRepository(appDb),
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

  group('Phase 2: Kasbon, Nota Digital BON, Produk & Stok', () {
    test('DP receipt -> partial & full debt payments -> void payment -> void receipt', () async {
      final env = await _openPhase2TestEnv();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Warung Sejahtera',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 100000,
      );
      final tunai = (await env.walletRepo.getWalletsWithBalances(biz.id)).first;

      final prod = await env.productRepo.createProduct(
        businessId: biz.id,
        nama: 'Beras Premium 5kg',
        skuBarcode: '899123456',
        hargaBeliHpp: 15000,
        hargaJual: 25000,
        stokSaatIni: 10,
        stokMinimum: 3,
      );

      final contact = await env.contactRepo.createContact(
        businessId: biz.id,
        nama: 'Bu Ani',
        noWa: '081234567890',
        tipe: ContactType.pelanggan,
      );

      // 1. Create DP Receipt: 2 pcs x 25.000 = 50.000, DP 20.000
      final createdReceipt = await env.receiptRepo.createReceipt(
        businessId: biz.id,
        walletId: tunai.id,
        contactId: contact.id,
        items: <ReceiptItemDraft>[
          ReceiptItemDraft(
            productId: prod.id,
            namaItem: prod.nama,
            qty: 2,
            hargaSatuan: prod.hargaJual,
            hppSatuan: prod.hargaBeliHpp,
          ),
        ],
        dibayar: 20000,
        statusBayar: ReceiptPaymentStatus.dp,
        tanggalLokal: '2026-11-30',
        tanggalJatuhTempo: '2026-12-07',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      // Verify wallet == 120.000, stock == 8, debt == 30.000 BELUM_LUNAS
      var wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.first.saldoAkhir, 120000);

      var prodFound = await env.productRepo.findByBarcode(biz.id, '899123456');
      expect(prodFound?.stokSaatIni, 8);

      var openDebts = await env.debtRepo.getDebts(
        biz.id,
        jenis: DebtType.piutang,
      );
      expect(openDebts.length, 1);
      final debtId = openDebts.first.debt.id;
      expect(openDebts.first.debt.nominalPokok, 30000);
      expect(openDebts.first.debt.status, DebtStatus.belumLunas);
      expect(openDebts.first.debt.receiptId, createdReceipt.receipt.id);

      // 2. Pay partial installment 10.000
      await env.debtRepo.payDebt(
        debtId: debtId,
        walletId: tunai.id,
        nominal: 10000,
        tanggalLokal: '2026-11-30',
        catatan: 'Cicilan 1',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.first.saldoAkhir, 130000);
      openDebts = await env.debtRepo.getDebts(biz.id, jenis: DebtType.piutang);
      expect(openDebts.first.debt.status, DebtStatus.cicil);
      expect(openDebts.first.debt.sisaKasbon, 20000);

      // 3. Pay remaining 20.000 -> LUNAS
      final payment2 = await env.debtRepo.payDebt(
        debtId: debtId,
        walletId: tunai.id,
        nominal: 20000,
        tanggalLokal: '2026-11-30',
        catatan: 'Pelunasan',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.first.saldoAkhir, 150000);
      final paidDebts = await env.debtRepo.getDebts(biz.id, onlyPaid: true);
      expect(paidDebts.length, 1);
      expect(paidDebts.first.debt.status, DebtStatus.lunas);
      expect(paidDebts.first.debt.sisaKasbon, 0);

      // 4. Void payment2 -> reverts to CICIL sisa 20.000 & wallet 130.000
      await env.debtRepo.voidDebtPayment(payment2.id);
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.first.saldoAkhir, 130000);
      openDebts = await env.debtRepo.getDebts(biz.id, jenis: DebtType.piutang);
      expect(openDebts.first.debt.status, DebtStatus.cicil);
      expect(openDebts.first.debt.sisaKasbon, 20000);

      // 5. Void the entire Receipt -> reverts cash to 100.000, stock to 10, debt voided
      final voidedReceipt = await env.receiptRepo.voidReceipt(
        createdReceipt.receipt.id,
      );
      expect(voidedReceipt, isTrue);
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);

      wallets = await env.walletRepo.getWalletsWithBalances(biz.id);
      expect(wallets.first.saldoAkhir, 100000);

      prodFound = await env.productRepo.findByBarcode(biz.id, '899123456');
      expect(prodFound?.stokSaatIni, 10);

      final summaryAfterVoid = await env.debtRepo.getDebtSummary(
        biz.id,
        todayYmd: DateHelper.toLocalDateKey(DateTime.now()),
      );
      expect(summaryAfterVoid.totalPiutangAktif, 0);
    });

    test('Restock with expense, Stock Opname, Contact archive/delete & live Provider sync', () async {
      final env = await _openPhase2TestEnv();
      addTearDown(env.appDb.close);

      final undoCtrl = UndoController();
      addTearDown(undoCtrl.dispose);
      final cashProvider = CashbookProvider(
        txRepo: env.txRepo,
        walletRepo: env.walletRepo,
        opnameRepo: env.opnameRepo,
        recurringRepo: env.recurringRepo,
        undoController: undoCtrl,
      );
      addTearDown(cashProvider.dispose);
      final debtProvider = DebtProvider(
        debtRepo: env.debtRepo,
        contactRepo: env.contactRepo,
        onCashbookChanged: cashProvider.refreshAll,
      );
      addTearDown(debtProvider.dispose);
      final prodProvider = ProductReceiptProvider(
        productRepo: env.productRepo,
        receiptRepo: env.receiptRepo,
        onCashbookChanged: cashProvider.refreshAll,
        onDebtChanged: debtProvider.refreshAll,
      );
      addTearDown(prodProvider.dispose);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Toko Sinar',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 200000,
      );
      await cashProvider.refreshAll(biz.id);
      await debtProvider.refreshAll(biz.id);
      await prodProvider.refreshAll(biz.id);

      final tunaiId = cashProvider.wallets.first.id;
      final prod = await prodProvider.createProduct(
        businessId: biz.id,
        nama: 'Gula Pasir 1kg',
        hargaBeliHpp: 14000,
        hargaJual: 18000,
        stokSaatIni: 4,
        stokMinimum: 5,
      );
      expect(prodProvider.lowStockCount, 1);

      // Restock +10 with expense 140.000 -> syncs CashbookProvider live
      await prodProvider.restockProduct(
        businessId: biz.id,
        productId: prod.id,
        qtyAdded: 10,
        totalCost: 140000,
        recordExpense: true,
        walletId: tunaiId,
        tanggalLokal: '2026-11-30',
      );
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      expect(cashProvider.totalKas, 60000);
      expect(prodProvider.products.first.stokSaatIni, 14);
      expect(prodProvider.lowStockCount, 0);

      // Stock opname to 12
      await prodProvider.adjustProductStock(
        businessId: biz.id,
        productId: prod.id,
        newStock: 12,
        reason: 'Kemasan sobek 2 pcs',
      );
      expect(prodProvider.products.first.stokSaatIni, 12);

      // Contact with debt -> force delete preserves FK & 0-discrepancy
      final c = await debtProvider.createContact(
        businessId: biz.id,
        nama: 'Pak Budi',
        tipe: ContactType.pelanggan,
      );
      await debtProvider.createDebt(
        businessId: biz.id,
        contactId: c.id,
        jenis: DebtType.piutang,
        nominalPokok: 50000,
        tanggalMulai: '2026-11-30',
      );
      expect(debtProvider.summary.totalPiutangAktif, 50000);

      await debtProvider.forceDeleteContact(c.id);
      await _expectZeroDiscrepancy(env.walletRepo, biz.id);
      expect(debtProvider.summary.totalPiutangAktif, 0);
      expect(debtProvider.contacts, isEmpty);
    });
  });
}
