import 'package:bon_umkm/data/database/app_database.dart';
import 'package:bon_umkm/data/models/business.dart';
import 'package:bon_umkm/data/models/contact.dart';
import 'package:bon_umkm/data/models/debt.dart';
import 'package:bon_umkm/data/models/transaction.dart';
import 'package:bon_umkm/data/models/wallet.dart';
import 'package:bon_umkm/data/repositories/business_repo.dart';
import 'package:bon_umkm/data/repositories/contact_repo.dart';
import 'package:bon_umkm/data/repositories/debt_repo.dart';
import 'package:bon_umkm/data/repositories/product_repo.dart';
import 'package:bon_umkm/data/repositories/report_repo.dart';
import 'package:bon_umkm/data/repositories/transaction_repo.dart';
import 'package:bon_umkm/data/repositories/wallet_repo.dart';
import 'package:bon_umkm/services/excel_export_service.dart';
import 'package:bon_umkm/services/pdf_export_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({
  AppDatabase appDb,
  BusinessRepository bizRepo,
  WalletRepository walletRepo,
  TransactionRepository txRepo,
  ContactRepository contactRepo,
  DebtRepository debtRepo,
  ProductRepository productRepo,
  ReportRepository reportRepo,
})> _openPhase3Env() async {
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
    txRepo: TransactionRepository(appDb),
    contactRepo: ContactRepository(appDb),
    debtRepo: DebtRepository(appDb),
    productRepo: ProductRepository(appDb),
    reportRepo: ReportRepository(appDb),
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('Phase 3: Financial Reports, Tax/KUR, Isolate Exports & Multi-Business', () {
    test('P&L, Cashflow & Balance Sheet reconcile with 0 discrepancy', () async {
      final env = await _openPhase3Env();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Toko Makmur',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 500000,
      );
      final tunai = (await env.walletRepo.getWalletsWithBalances(biz.id)).first;
      final qris = await env.walletRepo.createWallet(
        businessId: biz.id,
        nama: 'QRIS Toko',
        tipe: WalletType.ewallet,
        saldoAwal: 100000,
      );

      final cats = await env.bizRepo.getCategories(biz.id);
      final catOmzet =
          cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.omzet);
      final catHpp =
          cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.hpp);
      final catOps = cats
          .firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.operasional);
      final catPrive =
          cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.prive);
      final catModal =
          cats.firstWhere((c) => c.kelompokAkuntansi == AccountingGroup.modal);

      // Operating inflow with MDR: Bruto 1.000.000, MDR 7.000 -> Bersih 993.000
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: qris.id,
        categoryId: catOmzet.id,
        tipe: TransactionType.masuk,
        nominalBruto: 1000000,
        biayaAdminMdr: 7000,
        tanggalLokal: '2026-11-15',
      );
      // HPP 400.000 + Ops 100.000
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catHpp.id,
        tipe: TransactionType.keluar,
        nominalBruto: 400000,
        tanggalLokal: '2026-11-16',
      );
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catOps.id,
        tipe: TransactionType.keluar,
        nominalBruto: 100000,
        tanggalLokal: '2026-11-17',
      );

      // Non-operating: PRIVE 150.000, MODAL 300.000, TRANSFER 200.000 + admin 2.500
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catPrive.id,
        tipe: TransactionType.prive,
        nominalBruto: 150000,
        tanggalLokal: '2026-11-18',
      );
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        categoryId: catModal.id,
        tipe: TransactionType.modal,
        nominalBruto: 300000,
        tanggalLokal: '2026-11-18',
      );
      await env.walletRepo.transferWallet(
        businessId: biz.id,
        sourceWalletId: qris.id,
        targetWalletId: tunai.id,
        nominal: 200000,
        biayaAdmin: 2500,
        tanggalLokal: '2026-11-19',
      );

      // Stock HPP value: 10 * 25.000 = 250.000
      await env.productRepo.createProduct(
        businessId: biz.id,
        nama: 'Minyak Goreng 2L',
        hargaBeliHpp: 25000,
        hargaJual: 35000,
        stokSaatIni: 10,
      );

      // Piutang 120.000 & Utang 80.000
      final customer = await env.contactRepo.createContact(
        businessId: biz.id,
        nama: 'Bu Siti',
        tipe: ContactType.pelanggan,
      );
      final supplier = await env.contactRepo.createContact(
        businessId: biz.id,
        nama: 'Agen Sembako',
        tipe: ContactType.supplier,
      );
      await env.debtRepo.createDebt(
        businessId: biz.id,
        contactId: customer.id,
        jenis: DebtType.piutang,
        nominalPokok: 120000,
        tanggalMulai: '2026-11-20',
      );
      await env.debtRepo.createDebt(
        businessId: biz.id,
        contactId: supplier.id,
        jenis: DebtType.utang,
        nominalPokok: 80000,
        tanggalMulai: '2026-11-20',
      );

      final pl = await env.reportRepo.getProfitLoss(
        biz.id,
        startDate: '2026-11-01',
        endDate: '2026-11-30',
      );
      expect(pl.omzetBruto, 1000000);
      expect(pl.totalMdr, 7000);
      expect(pl.omzetBersih, 993000);
      expect(pl.totalHpp, 400000);
      expect(pl.labaKotor, 593000);
      expect(pl.bebanOperasional, 100000);
      expect(pl.labaBersih, 493000);

      final cf = await env.reportRepo.getCashflow(
        biz.id,
        startDate: '2026-11-01',
        endDate: '2026-11-30',
      );
      final totalKas = await env.walletRepo.getTotalKas(biz.id);
      expect(cf.saldoAwalPeriode, 600000);
      expect(cf.saldoAkhirPeriode, totalKas);
      expect(cf.operasionalMasuk, 993000);
      expect(cf.operasionalKeluar, 500000);
      expect(cf.suntikModal, 300000);
      expect(cf.privePemilik, 150000);
      expect(cf.biayaAdminTransfer, 2500);

      final bs = await env.reportRepo.getBalanceSheet(biz.id);
      expect(bs.totalKas, totalKas);
      expect(bs.totalPiutang, 120000);
      expect(bs.nilaiStokHpp, 250000);
      expect(bs.totalUtang, 80000);
      expect(bs.kekayaanBersih, bs.totalAset - bs.totalKewajiban);
      expect(bs.kekayaanBersih, totalKas + 120000 + 250000 - 80000);
    });

    test('UMKM Tax Tracker threshold 500M & 0.5% PPh calculation', () async {
      final env = await _openPhase3Env();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'UD Berkah',
        jenisUsaha: BusinessType.warungToko,
      );
      final tunai = (await env.walletRepo.getWalletsWithBalances(biz.id)).first;

      // Year revenue 400.000.000 -> tax 0
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        tipe: TransactionType.masuk,
        nominalBruto: 400000000,
        tanggalLokal: '2026-06-01',
      );
      var tax = await env.reportRepo.getUmkmTax(
        biz.id,
        year: 2026,
        tarifPajakPersen: 0.5,
      );
      expect(tax.omzetBrutoTahunan, 400000000);
      expect(tax.omzetKenaPajak, 0);
      expect(tax.estimasiPajak, 0);

      // Add 250.000.000 -> total 650.000.000 -> taxable 150.000.000 -> tax 750.000
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        tipe: TransactionType.masuk,
        nominalBruto: 250000000,
        tanggalLokal: '2026-10-15',
      );
      tax = await env.reportRepo.getUmkmTax(
        biz.id,
        year: 2026,
        tarifPajakPersen: 0.5,
      );
      expect(tax.omzetBrutoTahunan, 650000000);
      expect(tax.omzetKenaPajak, 150000000);
      expect(tax.estimasiPajak, 750000);
    });

    test('Isolate Excel (.xlsx) and PDF Period/KUR exports produce valid bytes', () async {
      final env = await _openPhase3Env();
      addTearDown(env.appDb.close);

      final biz = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Bakso Mantap',
        jenisUsaha: BusinessType.kulinerPkl,
        saldoAwalTunai: 150000,
        alamat: 'Jl. Merdeka No. 10',
        noWa: '08123456789',
      );
      final tunai = (await env.walletRepo.getWalletsWithBalances(biz.id)).first;
      await env.txRepo.createTransaction(
        businessId: biz.id,
        walletId: tunai.id,
        tipe: TransactionType.masuk,
        nominalBruto: 250000,
        tanggalLokal: '2026-11-30',
        catatan: 'Penjualan harian',
      );

      final payload = await env.reportRepo.buildExportPayload(
        business: biz,
        periodLabel: 'November 2026',
        startDate: '2026-11-01',
        endDate: '2026-11-30',
        kurMonths: 6,
      );

      final excelBytes = await ExcelExportService.generateBytes(payload);
      expect(excelBytes.length, greaterThan(500));
      // ZIP/XLSX magic header PK (0x50, 0x4B)
      expect(excelBytes[0], 0x50);
      expect(excelBytes[1], 0x4B);

      final periodPdf = await PdfExportService.generatePeriodPdfBytes(payload);
      expect(periodPdf.length, greaterThan(500));
      // %PDF magic header
      expect(periodPdf.sublist(0, 4), <int>[0x25, 0x50, 0x44, 0x46]);

      final kurPdf = await PdfExportService.generateKurPdfBytes(payload);
      expect(kurPdf.length, greaterThan(500));
      expect(kurPdf.sublist(0, 4), <int>[0x25, 0x50, 0x44, 0x46]);
    });

    test('Multi-Business isolation & Consolidated Report aggregation', () async {
      final env = await _openPhase3Env();
      addTearDown(env.appDb.close);

      final bizA = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Cabang Pusat',
        jenisUsaha: BusinessType.warungToko,
        saldoAwalTunai: 100000,
      );
      final bizB = await env.bizRepo.createBusinessWithDefaults(
        nama: 'Cabang Timur',
        jenisUsaha: BusinessType.kulinerPkl,
        saldoAwalTunai: 200000,
      );

      final wA = (await env.walletRepo.getWalletsWithBalances(bizA.id)).first;
      final wB = (await env.walletRepo.getWalletsWithBalances(bizB.id)).first;

      await env.txRepo.createTransaction(
        businessId: bizA.id,
        walletId: wA.id,
        tipe: TransactionType.masuk,
        nominalBruto: 300000,
        tanggalLokal: '2026-11-30',
      );
      await env.txRepo.createTransaction(
        businessId: bizB.id,
        walletId: wB.id,
        tipe: TransactionType.masuk,
        nominalBruto: 500000,
        tanggalLokal: '2026-11-30',
      );
      await env.txRepo.createTransaction(
        businessId: bizB.id,
        walletId: wB.id,
        tipe: TransactionType.keluar,
        nominalBruto: 120000,
        tanggalLokal: '2026-11-30',
      );

      final plA = await env.reportRepo.getProfitLoss(bizA.id);
      final plB = await env.reportRepo.getProfitLoss(bizB.id);
      expect(plA.labaBersih, 300000);
      expect(plB.labaBersih, 380000);

      final consolidated = await env.reportRepo.getConsolidatedReport();
      expect(consolidated.items.length, 2);
      // Kas: A (100k + 300k = 400k) + B (200k + 500k - 120k = 580k) = 980k
      expect(consolidated.totalKasSemua, 980000);
      expect(consolidated.totalOmzetSemua, 800000);
      expect(consolidated.totalBebanSemua, 120000);
      expect(consolidated.totalLabaSemua, 680000);
    });
  });
}
