import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../data/repositories/business_repo.dart';

class SettingsLicenseProvider extends ChangeNotifier {
  SettingsLicenseProvider(this._businessRepo);

  final BusinessRepository _businessRepo;

  static const String _themeKey = 'theme_mode';
  static const String _hideBalanceKey = 'hide_balance';
  static const String _stockModuleKey = 'enable_stock_module';
  static const String _operatorListKey = 'operator_list';
  static const String _activeOperatorKey = 'active_operator_name';

  ThemeMode _themeMode = ThemeMode.light;
  bool _hideBalance = false;
  bool _enableStockModule = true;
  List<String> _operators = <String>[AppConstants.defaultOperatorName];
  String _activeOperator = AppConstants.defaultOperatorName;
  final bool _isPro = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get hideBalance => _hideBalance;
  bool get enableStockModule => _enableStockModule;
  List<String> get operators => _operators;
  String get activeOperator => _activeOperator;
  bool get isPro => _isPro;

  Future<void> load() async {
    final savedTheme = await _businessRepo.getSetting(_themeKey);
    final savedHide = await _businessRepo.getSetting(_hideBalanceKey);
    final savedStock = await _businessRepo.getSetting(_stockModuleKey);
    final savedOpsJson = await _businessRepo.getSetting(_operatorListKey);
    final savedActiveOp = await _businessRepo.getSetting(_activeOperatorKey);

    _themeMode = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    _hideBalance = savedHide == '1';
    _enableStockModule = savedStock == null || savedStock == '1';

    if (savedOpsJson != null && savedOpsJson.isNotEmpty) {
      final decoded = jsonDecode(savedOpsJson);
      if (decoded is List) {
        final parsed = decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (parsed.isNotEmpty) {
          _operators = parsed;
        }
      }
    }
    if (!_operators.contains(AppConstants.defaultOperatorName)) {
      _operators = <String>[AppConstants.defaultOperatorName, ..._operators];
    }
    if (savedActiveOp != null && _operators.contains(savedActiveOp)) {
      _activeOperator = savedActiveOp;
    } else {
      _activeOperator = AppConstants.defaultOperatorName;
    }
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    await _businessRepo.setSetting(_themeKey, enabled ? 'dark' : 'light');
  }

  Future<void> toggleHideBalance() async {
    _hideBalance = !_hideBalance;
    notifyListeners();
    await _businessRepo.setSetting(_hideBalanceKey, _hideBalance ? '1' : '0');
  }

  Future<void> setEnableStockModule(bool enabled) async {
    _enableStockModule = enabled;
    notifyListeners();
    await _businessRepo.setSetting(_stockModuleKey, enabled ? '1' : '0');
  }

  Future<void> setActiveOperator(String name) async {
    if (!_operators.contains(name)) return;
    _activeOperator = name;
    notifyListeners();
    await _businessRepo.setSetting(_activeOperatorKey, name);
  }

  Future<void> addOperator(String rawName) async {
    final name = rawName.trim();
    if (name.isEmpty) return;
    if (!_operators.contains(name)) {
      _operators = <String>[..._operators, name];
      await _businessRepo.setSetting(_operatorListKey, jsonEncode(_operators));
    }
    _activeOperator = name;
    await _businessRepo.setSetting(_activeOperatorKey, name);
    notifyListeners();
  }

  Future<void> removeOperator(String name) async {
    if (name == AppConstants.defaultOperatorName) return;
    _operators = _operators.where((o) => o != name).toList();
    if (_activeOperator == name) {
      _activeOperator = AppConstants.defaultOperatorName;
      await _businessRepo.setSetting(_activeOperatorKey, _activeOperator);
    }
    await _businessRepo.setSetting(_operatorListKey, jsonEncode(_operators));
    notifyListeners();
  }
}
