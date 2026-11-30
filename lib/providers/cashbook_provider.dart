import 'package:flutter/foundation.dart';

import '../core/utils/currency_formatter.dart';
import '../core/utils/date_helper.dart';
import '../data/models/opname.dart';
import '../data/models/transaction.dart';
import '../data/models/wallet.dart';
import '../data/repositories/opname_repo.dart';
import '../data/repositories/recurring_repo.dart';
import '../data/repositories/transaction_repo.dart';
import '../data/repositories/wallet_repo.dart';
import 'undo_controller.dart';

class CashbookProvider extends ChangeNotifier {
  CashbookProvider({
    required TransactionRepository txRepo,
    required WalletRepository walletRepo,
    required OpnameRepository opnameRepo,
    required RecurringRepository recurringRepo,
    required UndoController undoController,
    this.activeOperatorGetter,
    this.onReportChanged,
  }) : _txRepo = txRepo,
       _walletRepo = walletRepo,
       _opnameRepo = opnameRepo,
       _recurringRepo = recurringRepo,
       _undoController = undoController;

  final TransactionRepository _txRepo;
  final WalletRepository _walletRepo;
  final OpnameRepository _opnameRepo;
  final RecurringRepository _recurringRepo;
  final UndoController _undoController;
  final String Function()? activeOperatorGetter;
  final Future<void> Function(String businessId)? onReportChanged;

  String get _operator => activeOperatorGetter?.call() ?? 'Pemilik';

  String? _activeBusinessId;
  List<WalletWithBalance> _wallets = <WalletWithBalance>[];
  int _totalKas = 0;
  PeriodFilter _periodFilter = PeriodFilter.hariIni;
  PeriodSummary _summary = const PeriodSummary();
  List<TransactionWithMeta> _transactions = <TransactionWithMeta>[];
  List<RecurringRule> _recurringRules = <RecurringRule>[];
  String _searchQuery = '';
  String? _selectedCategoryId;
  bool _isLoading = false;

  String? get activeBusinessId => _activeBusinessId;
  List<WalletWithBalance> get wallets => _wallets;
  int get totalKas => _totalKas;
  PeriodFilter get periodFilter => _periodFilter;
  PeriodSummary get summary => _summary;
  List<TransactionWithMeta> get transactions => _transactions;
  List<RecurringRule> get recurringRules => _recurringRules;
  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  bool get isLoading => _isLoading;

  List<RecurringRule> get dueRecurringRules {
    final today = DateHelper.toLocalDateKey(DateTime.now());
    return _recurringRules
        .where((r) => r.isActive && r.tanggalBerikutnya.compareTo(today) <= 0)
        .toList();
  }

  Future<void> refreshAll(String businessId) async {
    _activeBusinessId = businessId;
    _isLoading = true;
    notifyListeners();
    await _reloadData(businessId);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _reloadData(String businessId) async {
    final range = DateHelper.rangeForPeriod(_periodFilter);
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _walletRepo.getWalletsWithBalances(businessId),
      _walletRepo.getTotalKas(businessId),
      _txRepo.getPeriodSummary(
        businessId,
        startDate: range.startDate,
        endDate: range.endDate,
      ),
      _txRepo.getTransactions(
        businessId,
        startDate: range.startDate,
        endDate: range.endDate,
        categoryId: _selectedCategoryId,
        searchQuery: _searchQuery,
      ),
      _recurringRepo.getRecurringRules(businessId),
    ]);

    _wallets = results[0] as List<WalletWithBalance>;
    _totalKas = results[1] as int;
    _summary = results[2] as PeriodSummary;
    _transactions = results[3] as List<TransactionWithMeta>;
    _recurringRules = results[4] as List<RecurringRule>;
  }

  Future<void> setPeriodFilter(PeriodFilter filter) async {
    if (_periodFilter == filter) return;
    _periodFilter = filter;
    final bizId = _activeBusinessId;
    if (bizId != null) await _reloadData(bizId);
    notifyListeners();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      final range = DateHelper.rangeForPeriod(_periodFilter);
      _transactions = await _txRepo.getTransactions(
        bizId,
        startDate: range.startDate,
        endDate: range.endDate,
        categoryId: _selectedCategoryId,
        searchQuery: _searchQuery,
      );
    }
    notifyListeners();
  }

  Future<void> setCategoryFilter(String? categoryId) async {
    _selectedCategoryId = categoryId;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      final range = DateHelper.rangeForPeriod(_periodFilter);
      _transactions = await _txRepo.getTransactions(
        bizId,
        startDate: range.startDate,
        endDate: range.endDate,
        categoryId: _selectedCategoryId,
        searchQuery: _searchQuery,
      );
    }
    notifyListeners();
  }

  Future<BonTransaction> recordTransaction({
    required String businessId,
    required String walletId,
    String? categoryId,
    required TransactionType tipe,
    required int nominalBruto,
    int biayaAdminMdr = 0,
    required String tanggalLokal,
    String catatan = '',
    String? fotoNotaPath,
    bool showUndoToast = true,
  }) async {
    final tx = await _txRepo.createTransaction(
      businessId: businessId,
      walletId: walletId,
      categoryId: categoryId,
      tipe: tipe,
      nominalBruto: nominalBruto,
      biayaAdminMdr: biayaAdminMdr,
      tanggalLokal: tanggalLokal,
      catatan: catatan,
      fotoNotaPath: fotoNotaPath,
      operatorNama: _operator,
    );

    await _reloadData(businessId);
    notifyListeners();
    await onReportChanged?.call(businessId);

    if (showUndoToast) {
      _undoController.show(
        transactionId: tx.id,
        message:
            '${tipe.label} ${CurrencyFormatter.formatRp(tx.nominalBersih)} dicatat',
        onUndo: (txId) async {
          await voidTransaction(txId, reason: 'Undo cepat 5 detik');
        },
      );
    }
    return tx;
  }

  Future<void> editTransaction({
    required String transactionId,
    required String newWalletId,
    String? newCategoryId,
    required int newNominalBruto,
    int newBiayaAdminMdr = 0,
    required String newTanggalLokal,
    required String newCatatan,
    String? newFotoNotaPath,
  }) async {
    await _txRepo.editTransaction(
      transactionId: transactionId,
      newWalletId: newWalletId,
      newCategoryId: newCategoryId,
      newNominalBruto: newNominalBruto,
      newBiayaAdminMdr: newBiayaAdminMdr,
      newTanggalLokal: newTanggalLokal,
      newCatatan: newCatatan,
      newFotoNotaPath: newFotoNotaPath,
      operatorNama: _operator,
    );
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reloadData(bizId);
      notifyListeners();
      await onReportChanged?.call(bizId);
    }
  }

  Future<bool> voidTransaction(
    String transactionId, {
    String reason = '',
  }) async {
    final voided = await _txRepo.voidTransaction(
      transactionId,
      reason: reason,
      operatorNama: _operator,
    );
    final bizId = _activeBusinessId;
    if (voided && bizId != null) {
      await _reloadData(bizId);
      notifyListeners();
      await onReportChanged?.call(bizId);
    }
    return voided;
  }

  Future<Wallet> createWallet({
    required String businessId,
    required String nama,
    required WalletType tipe,
    int saldoAwal = 0,
  }) async {
    final wallet = await _walletRepo.createWallet(
      businessId: businessId,
      nama: nama,
      tipe: tipe,
      saldoAwal: saldoAwal,
      operatorNama: _operator,
    );
    await _reloadData(businessId);
    notifyListeners();
    await onReportChanged?.call(businessId);
    return wallet;
  }

  Future<void> updateWalletName({
    required String walletId,
    required String nama,
  }) async {
    await _walletRepo.updateWalletName(walletId: walletId, nama: nama);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reloadData(bizId);
      notifyListeners();
    }
  }

  Future<void> archiveWallet({
    required String walletId,
    bool forceZeroAdjust = false,
  }) async {
    await _walletRepo.archiveWallet(
      walletId: walletId,
      forceZeroAdjust: forceZeroAdjust,
      operatorNama: _operator,
    );
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reloadData(bizId);
      notifyListeners();
      await onReportChanged?.call(bizId);
    }
  }

  Future<void> transferWallet({
    required String businessId,
    required String sourceWalletId,
    required String targetWalletId,
    required int nominal,
    int biayaAdmin = 0,
    required String tanggalLokal,
    String catatan = '',
  }) async {
    final txId = await _walletRepo.transferWallet(
      businessId: businessId,
      sourceWalletId: sourceWalletId,
      targetWalletId: targetWalletId,
      nominal: nominal,
      biayaAdmin: biayaAdmin,
      tanggalLokal: tanggalLokal,
      catatan: catatan,
      operatorNama: _operator,
    );
    await _reloadData(businessId);
    notifyListeners();
    await onReportChanged?.call(businessId);

    _undoController.show(
      transactionId: txId,
      message: 'Transfer ${CurrencyFormatter.formatRp(nominal)} berhasil',
      onUndo: (id) async {
        await voidTransaction(id, reason: 'Undo transfer cepat');
      },
    );
  }

  Future<CashOpname> saveCashOpname({
    required String businessId,
    required String walletId,
    required String tanggalLokal,
    required Map<int, int> counts,
    required bool createAdjustment,
    String catatan = '',
  }) async {
    final opname = await _opnameRepo.saveCashOpname(
      businessId: businessId,
      walletId: walletId,
      tanggalLokal: tanggalLokal,
      counts: counts,
      createAdjustment: createAdjustment,
      catatan: catatan,
      operatorNama: _operator,
    );
    await _reloadData(businessId);
    notifyListeners();
    await onReportChanged?.call(businessId);
    return opname;
  }

  Future<List<CashOpname>> getOpnameHistory(String businessId) {
    return _opnameRepo.getOpnameHistory(businessId);
  }

  Future<void> addRecurringRule({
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
    await _recurringRepo.createRecurringRule(
      businessId: businessId,
      walletId: walletId,
      categoryId: categoryId,
      judul: judul,
      tipe: tipe,
      nominal: nominal,
      frekuensi: frekuensi,
      tanggalBerikutnya: tanggalBerikutnya,
      catatan: catatan,
    );
    await _reloadData(businessId);
    notifyListeners();
  }

  Future<void> executeRecurringRule(String ruleId) async {
    final tx = await _recurringRepo.executeRecurringRule(
      ruleId,
      operatorNama: _operator,
    );
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reloadData(bizId);
      notifyListeners();
      await onReportChanged?.call(bizId);
    }
    _undoController.show(
      transactionId: tx.id,
      message:
          'Transaksi rutin dicatat (${CurrencyFormatter.formatRp(tx.nominalBersih)})',
      onUndo: (id) async {
        await voidTransaction(id, reason: 'Undo transaksi rutin');
      },
    );
  }

  Future<void> toggleRecurringRule(String ruleId, bool isActive) async {
    await _recurringRepo.toggleRecurringRule(ruleId, isActive);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      _recurringRules = await _recurringRepo.getRecurringRules(bizId);
      notifyListeners();
    }
  }

  Future<void> deleteRecurringRule(String ruleId) async {
    await _recurringRepo.deleteRecurringRule(ruleId);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      _recurringRules = await _recurringRepo.getRecurringRules(bizId);
      notifyListeners();
    }
  }
}
