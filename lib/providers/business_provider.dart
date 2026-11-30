import 'package:flutter/foundation.dart';

import '../data/models/business.dart';
import '../data/repositories/business_repo.dart';

class BusinessProvider extends ChangeNotifier {
  BusinessProvider(
    this._businessRepo, {
    this.onBusinessSwitched,
    this.activeOperatorGetter,
  });

  final BusinessRepository _businessRepo;
  Future<void> Function(Business business)? onBusinessSwitched;
  String Function()? activeOperatorGetter;

  List<Business> _businesses = <Business>[];
  Business? _activeBusiness;
  List<CategoryModel> _categories = <CategoryModel>[];
  bool _isLoading = true;

  List<Business> get businesses => _businesses;
  Business? get activeBusiness => _activeBusiness;
  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  bool get needsOnboarding => !_isLoading && _businesses.isEmpty;

  String get _operator => activeOperatorGetter?.call() ?? 'Pemilik';

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    _businesses = await _businessRepo.getActiveBusinesses();
    if (_businesses.isNotEmpty) {
      final savedBizId = await _businessRepo.getSetting('active_business_id');
      _activeBusiness = _businesses.firstWhere(
        (b) => b.id == savedBizId,
        orElse: () => _businesses.first,
      );
      _categories = await _businessRepo.getCategories(_activeBusiness!.id);
    } else {
      _activeBusiness = null;
      _categories = <CategoryModel>[];
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<Business> completeOnboarding({
    required String nama,
    required BusinessType jenisUsaha,
    int saldoAwalTunai = 0,
    String alamat = '',
    String noWa = '',
  }) async {
    final created = await _businessRepo.createBusinessWithDefaults(
      nama: nama,
      jenisUsaha: jenisUsaha,
      saldoAwalTunai: saldoAwalTunai,
      alamat: alamat,
      noWa: noWa,
    );
    _businesses = await _businessRepo.getActiveBusinesses();
    _activeBusiness = created;
    _categories = await _businessRepo.getCategories(created.id);
    await _businessRepo.setSetting('active_business_id', created.id);
    notifyListeners();
    return created;
  }

  Future<Business> createBranchBusiness({
    required String nama,
    required BusinessType jenisUsaha,
    int saldoAwalTunai = 0,
    String alamat = '',
    String noWa = '',
  }) async {
    final created = await completeOnboarding(
      nama: nama,
      jenisUsaha: jenisUsaha,
      saldoAwalTunai: saldoAwalTunai,
      alamat: alamat,
      noWa: noWa,
    );
    await onBusinessSwitched?.call(created);
    return created;
  }

  Future<void> switchBusiness(String businessId) async {
    final found = _businesses.where((b) => b.id == businessId).toList();
    if (found.isEmpty) return;
    final target = found.first;
    _activeBusiness = target;
    _categories = await _businessRepo.getCategories(target.id);
    await _businessRepo.setSetting('active_business_id', target.id);
    notifyListeners();
    await onBusinessSwitched?.call(target);
  }

  Future<void> updateActiveBusinessProfile(Business updated) async {
    await _businessRepo.updateBusinessProfile(
      updated,
      operatorNama: _operator,
    );
    _businesses = await _businessRepo.getActiveBusinesses();
    _activeBusiness = _businesses.firstWhere(
      (b) => b.id == updated.id,
      orElse: () => updated,
    );
    notifyListeners();
    await onBusinessSwitched?.call(_activeBusiness!);
  }

  Future<void> refreshCategories() async {
    final biz = _activeBusiness;
    if (biz == null) return;
    _categories = await _businessRepo.getCategories(biz.id);
    notifyListeners();
  }

  Future<CategoryModel> addCategory({
    required String nama,
    required String tipe,
    required AccountingGroup kelompokAkuntansi,
    int iconCode = 0xe59c,
    String colorHex = '#10B981',
  }) async {
    final biz = _activeBusiness;
    if (biz == null) {
      throw StateError('Belum ada profil usaha aktif.');
    }
    final cat = await _businessRepo.addCategory(
      businessId: biz.id,
      nama: nama,
      tipe: tipe,
      kelompokAkuntansi: kelompokAkuntansi,
      iconCode: iconCode,
      colorHex: colorHex,
    );
    _categories = await _businessRepo.getCategories(biz.id);
    notifyListeners();
    return cat;
  }

  List<CategoryModel> categoriesForType(String tipe) {
    return _categories.where((c) => c.tipe == tipe).toList();
  }
}
