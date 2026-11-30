import 'package:flutter/material.dart';

import '../data/repositories/business_repo.dart';

class SettingsLicenseProvider extends ChangeNotifier {
  SettingsLicenseProvider(this._businessRepo);

  final BusinessRepository _businessRepo;

  static const String _themeKey = 'theme_mode';
  static const String _hideBalanceKey = 'hide_balance';
  static const String _stockModuleKey = 'enable_stock_module';

  ThemeMode _themeMode = ThemeMode.light;
  bool _hideBalance = false;
  bool _enableStockModule = true;
  final bool _isPro = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get hideBalance => _hideBalance;
  bool get enableStockModule => _enableStockModule;
  bool get isPro => _isPro;

  Future<void> load() async {
    final savedTheme = await _businessRepo.getSetting(_themeKey);
    final savedHide = await _businessRepo.getSetting(_hideBalanceKey);
    final savedStock = await _businessRepo.getSetting(_stockModuleKey);

    _themeMode = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    _hideBalance = savedHide == '1';
    _enableStockModule = savedStock == null || savedStock == '1';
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
}
