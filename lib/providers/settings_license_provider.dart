import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';
import '../data/models/app_settings_models.dart';
import '../data/repositories/business_repo.dart';

class SettingsLicenseProvider extends ChangeNotifier {
  SettingsLicenseProvider(this._businessRepo);

  final BusinessRepository _businessRepo;

  static const String _themeKey = 'theme_mode';
  static const String _hideBalanceKey = 'hide_balance';
  static const String _defaultHideBalanceKey = 'default_hide_balance_on_launch';
  static const String _stockModuleKey = 'enable_stock_module';
  static const String _receiptModuleKey = 'enable_receipt_module';
  static const String _taxKurModuleKey = 'enable_tax_kur_module';
  static const String _operatorListKey = 'operator_list';
  static const String _activeOperatorKey = 'active_operator_name';
  static const String _wallpaperPresetKey = 'wallpaper_preset';
  static const String _customWallpaperPathKey = 'custom_wallpaper_path';
  static const String _cardOpacityKey = 'card_opacity';
  static const String _hapticEnabledKey = 'haptic_enabled';
  static const String _printerNameKey = 'thermal_printer_name';
  static const String _printerAddressKey = 'thermal_printer_address';
  static const String _printerWidthKey = 'thermal_printer_width_mm';
  static const String _autoLockKey = 'auto_lock_timeout';
  static const String _lastDriveBackupKey = 'last_drive_backup_at';
  static const String _seenToursKey = 'seen_spotlight_tours';

  static const List<String> allTourKeys = <String>[
    'home',
    'kasbon',
    'usaha',
    'laporan',
    'receipt_builder',
    'cash_opname',
  ];

  ThemeMode _themeMode = ThemeMode.light;
  bool _hideBalance = false;
  bool _defaultHideBalanceOnLaunch = false;
  bool _enableStockModule = true;
  bool _enableReceiptModule = true;
  bool _enableTaxKurModule = true;
  WallpaperPreset _wallpaperPreset = WallpaperPreset.clean;
  String? _customWallpaperPath;
  double _cardOpacity = 0.94;
  bool _hapticEnabled = true;
  String? _printerName;
  String? _printerAddress;
  int _printerPaperWidthMm = 58;
  AutoLockTimeout _autoLockTimeout = AutoLockTimeout.oneMinute;
  String? _lastDriveBackupAt;
  Set<String> _seenTours = <String>{};
  List<String> _operators = <String>[AppConstants.defaultOperatorName];
  String _activeOperator = AppConstants.defaultOperatorName;
  bool _isPro = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get hideBalance => _hideBalance;
  bool get defaultHideBalanceOnLaunch => _defaultHideBalanceOnLaunch;
  bool get enableStockModule => _enableStockModule;
  bool get enableReceiptModule => _enableReceiptModule;
  bool get enableTaxKurModule => _enableTaxKurModule;
  WallpaperPreset get wallpaperPreset => _wallpaperPreset;
  String? get customWallpaperPath => _customWallpaperPath;
  double get cardOpacity => _cardOpacity;
  double get effectiveCardOpacity =>
      _wallpaperPreset == WallpaperPreset.clean ? 1.0 : _cardOpacity;
  bool get hapticEnabled => _hapticEnabled;
  String? get printerName => _printerName;
  String? get printerAddress => _printerAddress;
  int get printerPaperWidthMm => _printerPaperWidthMm;
  AutoLockTimeout get autoLockTimeout => _autoLockTimeout;
  String? get lastDriveBackupAt => _lastDriveBackupAt;
  List<String> get operators => _operators;
  String get activeOperator => _activeOperator;
  bool get isPro => _isPro;

  bool hasSeenTour(String key) => _seenTours.contains(key);

  void triggerLightHaptic() {
    if (_hapticEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  Future<void> load({bool applyLaunchHideBalance = true}) async {
    final savedTheme = await _businessRepo.getSetting(_themeKey);
    final savedHide = await _businessRepo.getSetting(_hideBalanceKey);
    final savedDefaultHide = await _businessRepo.getSetting(
      _defaultHideBalanceKey,
    );
    final savedStock = await _businessRepo.getSetting(_stockModuleKey);
    final savedReceipt = await _businessRepo.getSetting(_receiptModuleKey);
    final savedTaxKur = await _businessRepo.getSetting(_taxKurModuleKey);
    final savedOpsJson = await _businessRepo.getSetting(_operatorListKey);
    final savedActiveOp = await _businessRepo.getSetting(_activeOperatorKey);
    final savedPreset = await _businessRepo.getSetting(_wallpaperPresetKey);
    final savedWallPath = await _businessRepo.getSetting(
      _customWallpaperPathKey,
    );
    final savedOpacity = await _businessRepo.getSetting(_cardOpacityKey);
    final savedHaptic = await _businessRepo.getSetting(_hapticEnabledKey);
    final savedPrinterName = await _businessRepo.getSetting(_printerNameKey);
    final savedPrinterAddr = await _businessRepo.getSetting(_printerAddressKey);
    final savedPrinterWidth = await _businessRepo.getSetting(_printerWidthKey);
    final savedAutoLock = await _businessRepo.getSetting(_autoLockKey);
    final savedDriveAt = await _businessRepo.getSetting(_lastDriveBackupKey);
    final savedToursJson = await _businessRepo.getSetting(_seenToursKey);
    final savedIsPro = await _businessRepo.getSetting('is_pro');

    _themeMode = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
    _defaultHideBalanceOnLaunch = savedDefaultHide == '1';
    _hideBalance = applyLaunchHideBalance && _defaultHideBalanceOnLaunch
        ? true
        : (savedHide == '1');
    _enableStockModule = savedStock == null || savedStock == '1';
    _enableReceiptModule = savedReceipt == null || savedReceipt == '1';
    _enableTaxKurModule = savedTaxKur == null || savedTaxKur == '1';
    _wallpaperPreset = WallpaperPreset.fromCode(savedPreset);
    _customWallpaperPath =
        (savedWallPath != null && savedWallPath.isNotEmpty) ? savedWallPath : null;
    _cardOpacity = (double.tryParse(savedOpacity ?? '') ?? 0.94).clamp(
      0.75,
      1.0,
    );
    _hapticEnabled = savedHaptic == null || savedHaptic == '1';
    _printerName =
        (savedPrinterName != null && savedPrinterName.isNotEmpty)
            ? savedPrinterName
            : null;
    _printerAddress =
        (savedPrinterAddr != null && savedPrinterAddr.isNotEmpty)
            ? savedPrinterAddr
            : null;
    _printerPaperWidthMm = savedPrinterWidth == '80' ? 80 : 58;
    _autoLockTimeout = AutoLockTimeout.fromCode(savedAutoLock);
    _lastDriveBackupAt =
        (savedDriveAt != null && savedDriveAt.isNotEmpty) ? savedDriveAt : null;
    _isPro = savedIsPro == '1' || savedIsPro == 'true';

    _seenTours = <String>{};
    if (savedToursJson != null && savedToursJson.isNotEmpty) {
      final decoded = jsonDecode(savedToursJson);
      if (decoded is List) {
        _seenTours = decoded.map((e) => e.toString()).toSet();
      }
    }

    _operators = <String>[AppConstants.defaultOperatorName];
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
    _activeOperator = (savedActiveOp != null && _operators.contains(savedActiveOp))
        ? savedActiveOp
        : AppConstants.defaultOperatorName;
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    _themeMode = enabled ? ThemeMode.dark : ThemeMode.light;
    triggerLightHaptic();
    notifyListeners();
    await _businessRepo.setSetting(_themeKey, enabled ? 'dark' : 'light');
  }

  Future<void> toggleHideBalance() async {
    _hideBalance = !_hideBalance;
    triggerLightHaptic();
    notifyListeners();
    await _businessRepo.setSetting(_hideBalanceKey, _hideBalance ? '1' : '0');
  }

  Future<void> setDefaultHideBalanceOnLaunch(bool enabled) async {
    _defaultHideBalanceOnLaunch = enabled;
    if (enabled) _hideBalance = true;
    notifyListeners();
    await _businessRepo.setSetting(
      _defaultHideBalanceKey,
      enabled ? '1' : '0',
    );
    if (enabled) {
      await _businessRepo.setSetting(_hideBalanceKey, '1');
    }
  }

  Future<void> setEnableStockModule(bool enabled) async {
    _enableStockModule = enabled;
    notifyListeners();
    await _businessRepo.setSetting(_stockModuleKey, enabled ? '1' : '0');
  }

  Future<void> setEnableReceiptModule(bool enabled) async {
    _enableReceiptModule = enabled;
    notifyListeners();
    await _businessRepo.setSetting(_receiptModuleKey, enabled ? '1' : '0');
  }

  Future<void> setEnableTaxKurModule(bool enabled) async {
    _enableTaxKurModule = enabled;
    notifyListeners();
    await _businessRepo.setSetting(_taxKurModuleKey, enabled ? '1' : '0');
  }

  Future<void> setWallpaperPreset(WallpaperPreset preset) async {
    _wallpaperPreset = preset;
    notifyListeners();
    await _businessRepo.setSetting(_wallpaperPresetKey, preset.code);
  }

  Future<void> setCustomWallpaper(String path) async {
    _customWallpaperPath = path;
    _wallpaperPreset = WallpaperPreset.customPhoto;
    notifyListeners();
    await _businessRepo.setSetting(_customWallpaperPathKey, path);
    await _businessRepo.setSetting(
      _wallpaperPresetKey,
      WallpaperPreset.customPhoto.code,
    );
  }

  Future<void> setCardOpacity(double value) async {
    _cardOpacity = value.clamp(0.75, 1.0);
    notifyListeners();
    await _businessRepo.setSetting(
      _cardOpacityKey,
      _cardOpacity.toStringAsFixed(2),
    );
  }

  Future<void> setHapticEnabled(bool enabled) async {
    _hapticEnabled = enabled;
    notifyListeners();
    await _businessRepo.setSetting(_hapticEnabledKey, enabled ? '1' : '0');
  }

  Future<void> setFavoritePrinter(String name, String address) async {
    _printerName = name;
    _printerAddress = address;
    notifyListeners();
    await _businessRepo.setSetting(_printerNameKey, name);
    await _businessRepo.setSetting(_printerAddressKey, address);
  }

  Future<void> clearFavoritePrinter() async {
    _printerName = null;
    _printerAddress = null;
    notifyListeners();
    await _businessRepo.setSetting(_printerNameKey, '');
    await _businessRepo.setSetting(_printerAddressKey, '');
  }

  Future<void> setPrinterPaperWidthMm(int widthMm) async {
    _printerPaperWidthMm = widthMm >= 80 ? 80 : 58;
    notifyListeners();
    await _businessRepo.setSetting(
      _printerWidthKey,
      _printerPaperWidthMm.toString(),
    );
  }

  Future<void> setAutoLockTimeout(AutoLockTimeout timeout) async {
    _autoLockTimeout = timeout;
    notifyListeners();
    await _businessRepo.setSetting(_autoLockKey, timeout.code);
  }

  Future<void> setLastDriveBackupAt(String? iso) async {
    _lastDriveBackupAt = iso;
    notifyListeners();
    await _businessRepo.setSetting(_lastDriveBackupKey, iso ?? '');
  }

  Future<void> markTourSeen(String key) async {
    if (_seenTours.contains(key)) return;
    _seenTours = <String>{..._seenTours, key};
    notifyListeners();
    await _businessRepo.setSetting(
      _seenToursKey,
      jsonEncode(_seenTours.toList()),
    );
  }

  Future<void> markAllToursSeen() async {
    _seenTours = <String>{...allTourKeys};
    notifyListeners();
    await _businessRepo.setSetting(
      _seenToursKey,
      jsonEncode(_seenTours.toList()),
    );
  }

  Future<void> resetAllTours() async {
    _seenTours = <String>{};
    notifyListeners();
    await _businessRepo.setSetting(_seenToursKey, '[]');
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
