import 'package:flutter/foundation.dart';

import '../core/utils/date_helper.dart';
import '../data/models/contact.dart';
import '../data/models/debt.dart';
import '../data/repositories/contact_repo.dart';
import '../data/repositories/debt_repo.dart';

enum KasbonTab { piutang, utang, lunas }

class DebtProvider extends ChangeNotifier {
  DebtProvider({
    required DebtRepository debtRepo,
    required ContactRepository contactRepo,
    this.onCashbookChanged,
    this.activeOperatorGetter,
  }) : _debtRepo = debtRepo,
       _contactRepo = contactRepo;

  final DebtRepository _debtRepo;
  final ContactRepository _contactRepo;
  final Future<void> Function(String businessId)? onCashbookChanged;
  final String Function()? activeOperatorGetter;

  String get _operator => activeOperatorGetter?.call() ?? 'Pemilik';

  String? _activeBusinessId;
  DebtSummary _summary = const DebtSummary();
  List<DebtWithContact> _debts = <DebtWithContact>[];
  List<ContactWithBalance> _contacts = <ContactWithBalance>[];
  KasbonTab _activeTab = KasbonTab.piutang;
  bool _onlyDueFilter = false;
  String _searchQuery = '';
  bool _isLoading = false;

  DebtSummary get summary => _summary;
  List<DebtWithContact> get debts => _debts;
  List<ContactWithBalance> get contacts => _contacts;
  KasbonTab get activeTab => _activeTab;
  bool get onlyDueFilter => _onlyDueFilter;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;

  Future<void> refreshAll(String businessId) async {
    _activeBusinessId = businessId;
    _isLoading = true;
    notifyListeners();

    await _reload(businessId);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _reload(String businessId) async {
    final today = DateHelper.toLocalDateKey(DateTime.now());
    final isPaid = _activeTab == KasbonTab.lunas;
    final jenis = _activeTab == KasbonTab.piutang
        ? DebtType.piutang
        : (_activeTab == KasbonTab.utang ? DebtType.utang : null);

    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _debtRepo.getDebtSummary(businessId, todayYmd: today),
      _debtRepo.getDebts(
        businessId,
        jenis: jenis,
        onlyPaid: isPaid,
        onlyDueOrOverdue: !isPaid && _onlyDueFilter,
        todayYmd: today,
        searchQuery: _searchQuery,
      ),
      _contactRepo.getContacts(businessId),
    ]);

    _summary = results[0] as DebtSummary;
    _debts = results[1] as List<DebtWithContact>;
    _contacts = results[2] as List<ContactWithBalance>;
  }

  Future<void> setTab(KasbonTab tab) async {
    if (_activeTab == tab) return;
    _activeTab = tab;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
    }
    notifyListeners();
  }

  Future<void> setOnlyDueFilter(bool value) async {
    if (_onlyDueFilter == value) return;
    _onlyDueFilter = value;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
    }
    notifyListeners();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
    }
    notifyListeners();
  }

  Future<Contact> createContact({
    required String businessId,
    required String nama,
    String noWa = '',
    ContactType tipe = ContactType.pelanggan,
    String catatan = '',
  }) async {
    final created = await _contactRepo.createContact(
      businessId: businessId,
      nama: nama,
      noWa: noWa,
      tipe: tipe,
      catatan: catatan,
    );
    _contacts = await _contactRepo.getContacts(businessId);
    notifyListeners();
    return created;
  }

  Future<void> archiveContact(String contactId) async {
    await _contactRepo.archiveContact(contactId, operatorNama: _operator);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
      notifyListeners();
    }
  }

  Future<void> forceDeleteContact(String contactId) async {
    await _contactRepo.forceDeleteContact(contactId, operatorNama: _operator);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
      notifyListeners();
    }
  }

  Future<Debt> createDebt({
    required String businessId,
    required String contactId,
    required DebtType jenis,
    required int nominalPokok,
    required String tanggalMulai,
    String? tanggalJatuhTempo,
    String catatan = '',
  }) async {
    final debt = await _debtRepo.createDebt(
      businessId: businessId,
      contactId: contactId,
      jenis: jenis,
      nominalPokok: nominalPokok,
      tanggalMulai: tanggalMulai,
      tanggalJatuhTempo: tanggalJatuhTempo,
      catatan: catatan,
      operatorNama: _operator,
    );
    await _reload(businessId);
    notifyListeners();
    return debt;
  }

  Future<void> payDebt({
    required String debtId,
    required String walletId,
    required int nominal,
    required String tanggalLokal,
    String catatan = '',
  }) async {
    await _debtRepo.payDebt(
      debtId: debtId,
      walletId: walletId,
      nominal: nominal,
      tanggalLokal: tanggalLokal,
      catatan: catatan,
      operatorNama: _operator,
    );
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
      notifyListeners();
      await onCashbookChanged?.call(bizId);
    }
  }

  Future<void> voidDebtPayment(String paymentId) async {
    await _debtRepo.voidDebtPayment(paymentId, operatorNama: _operator);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
      notifyListeners();
      await onCashbookChanged?.call(bizId);
    }
  }

  Future<void> voidDebt(String debtId) async {
    await _debtRepo.voidDebt(debtId, operatorNama: _operator);
    final bizId = _activeBusinessId;
    if (bizId != null) {
      await _reload(bizId);
      notifyListeners();
      await onCashbookChanged?.call(bizId);
    }
  }

  Future<List<DebtPayment>> getDebtPayments(String debtId) {
    return _debtRepo.getDebtPayments(debtId);
  }
}
