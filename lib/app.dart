import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'core/constants/build_flags.dart';
import 'core/theme/bon_colors.dart';
import 'core/theme/bon_theme.dart';
import 'data/database/app_database.dart';
import 'data/models/app_settings_models.dart';
import 'data/repositories/backup_repo.dart';
import 'data/repositories/business_repo.dart';
import 'data/repositories/contact_repo.dart';
import 'data/repositories/debt_repo.dart';
import 'data/repositories/opname_repo.dart';
import 'data/repositories/product_repo.dart';
import 'data/repositories/receipt_repo.dart';
import 'data/repositories/recurring_repo.dart';
import 'data/repositories/report_repo.dart';
import 'data/repositories/transaction_repo.dart';
import 'data/repositories/wallet_repo.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/app_lock_screen.dart';
import 'features/shell/main_shell_screen.dart';
import 'providers/app_refresh_coordinator.dart';
import 'providers/business_provider.dart';
import 'providers/cashbook_provider.dart';
import 'providers/debt_provider.dart';
import 'providers/product_receipt_provider.dart';
import 'providers/report_provider.dart';
import 'providers/settings_license_provider.dart';
import 'providers/undo_controller.dart';
import 'services/app_lock_service.dart';
import 'services/backup_service.dart';
import 'services/customer_sync_service.dart';
import 'services/google_drive_backup_service.dart';
import 'services/license_service.dart';
import 'services/subscription_service.dart';

class BonApp extends StatefulWidget {
  const BonApp({super.key});

  @override
  State<BonApp> createState() => _BonAppState();
}

class _BonAppState extends State<BonApp> with WidgetsBindingObserver {
  late final AppDatabase _appDb;
  late final BusinessRepository _businessRepo;
  late final WalletRepository _walletRepo;
  late final OpnameRepository _opnameRepo;
  late final RecurringRepository _recurringRepo;
  late final TransactionRepository _txRepo;
  late final ContactRepository _contactRepo;
  late final DebtRepository _debtRepo;
  late final ProductRepository _productRepo;
  late final ReceiptRepository _receiptRepo;
  late final ReportRepository _reportRepo;
  late final BackupRepository _backupRepo;

  late final AppLockService _appLockService;
  late final BackupService _backupService;
  late final GoogleDriveBackupService _driveService;
  late final LicenseService _licenseService;
  late final CustomerSyncService _customerSyncService;
  late final SubscriptionService _subscriptionService;
  late final AppRefreshCoordinator _refreshCoordinator;

  late final UndoController _undoController;
  late final SettingsLicenseProvider _settingsProvider;
  late final BusinessProvider _businessProvider;
  late final CashbookProvider _cashbookProvider;
  late final DebtProvider _debtProvider;
  late final ProductReceiptProvider _productReceiptProvider;
  late final ReportProvider _reportProvider;

  bool _isLocked = false;
  bool _biometricEnabledForUnlock = false;
  int _lockGeneration = 0;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _appDb = AppDatabase.instance;
    _businessRepo = BusinessRepository(_appDb);
    _walletRepo = WalletRepository(_appDb);
    _opnameRepo = OpnameRepository(_appDb);
    _recurringRepo = RecurringRepository(_appDb);
    _txRepo = TransactionRepository(_appDb);
    _contactRepo = ContactRepository(_appDb);
    _debtRepo = DebtRepository(_appDb);
    _productRepo = ProductRepository(_appDb);
    _receiptRepo = ReceiptRepository(_appDb);
    _reportRepo = ReportRepository(_appDb);
    _backupRepo = BackupRepository(_appDb);

    _appLockService = AppLockService();
    _backupService = BackupService(_backupRepo);
    _driveService = GoogleDriveBackupService();
    _licenseService = LicenseService();
    _customerSyncService = CustomerSyncService();
    _subscriptionService = SubscriptionService();
    _refreshCoordinator = AppRefreshCoordinator(
      refreshAll: _reloadAllAfterRestore,
    );

    _undoController = UndoController();
    _settingsProvider = SettingsLicenseProvider(
      _businessRepo,
      licenseService: _licenseService,
      customerSyncService: _customerSyncService,
    );
    _reportProvider = ReportProvider(_reportRepo);
    _businessProvider = BusinessProvider(
      _businessRepo,
      activeOperatorGetter: () => _settingsProvider.activeOperator,
      onBusinessSwitched: (biz) async {
        await Future.wait<void>(<Future<void>>[
          _cashbookProvider.refreshAll(biz.id),
          _debtProvider.refreshAll(biz.id),
          _productReceiptProvider.refreshAll(biz.id),
          _reportProvider.refreshAll(biz),
        ]);
      },
    );
    _cashbookProvider = CashbookProvider(
      txRepo: _txRepo,
      walletRepo: _walletRepo,
      opnameRepo: _opnameRepo,
      recurringRepo: _recurringRepo,
      undoController: _undoController,
      activeOperatorGetter: () => _settingsProvider.activeOperator,
      onReportChanged: (_) async {
        final biz = _businessProvider.activeBusiness;
        if (biz != null) await _reportProvider.refreshAll(biz);
      },
    );
    _debtProvider = DebtProvider(
      debtRepo: _debtRepo,
      contactRepo: _contactRepo,
      activeOperatorGetter: () => _settingsProvider.activeOperator,
      onCashbookChanged: (bizId) async {
        await _cashbookProvider.refreshAll(bizId);
        final biz = _businessProvider.activeBusiness;
        if (biz != null) await _reportProvider.refreshAll(biz);
      },
    );
    _productReceiptProvider = ProductReceiptProvider(
      productRepo: _productRepo,
      receiptRepo: _receiptRepo,
      activeOperatorGetter: () => _settingsProvider.activeOperator,
      onCashbookChanged: (bizId) async {
        await _cashbookProvider.refreshAll(bizId);
        final biz = _businessProvider.activeBusiness;
        if (biz != null) await _reportProvider.refreshAll(biz);
      },
      onDebtChanged: _debtProvider.refreshAll,
    );
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _settingsProvider.load();
    await _businessProvider.init();
    final activeBiz = _businessProvider.activeBusiness;
    if (activeBiz != null) {
      await Future.wait<void>(<Future<void>>[
        _cashbookProvider.refreshAll(activeBiz.id),
        _debtProvider.refreshAll(activeBiz.id),
        _productReceiptProvider.refreshAll(activeBiz.id),
        _reportProvider.refreshAll(activeBiz),
      ]);
    }
    final pinEnabled = await _appLockService.isPinEnabled();
    final bioEnabled = await _appLockService.isBiometricEnabled();
    if (mounted && pinEnabled) {
      setState(() {
        _isLocked = true;
        _biometricEnabledForUnlock = bioEnabled;
        _lockGeneration++;
      });
    }

    if (kIsPlayStoreBuild) {
      await _subscriptionService.init(
        onEntitled: (productId) async {
          await _settingsProvider.activatePlayStoreEntitlement(productId);
        },
      );
    }

    // Background anti-clock HTTP Date check & AllADMIN sync (100% non-blocking).
    _licenseService.fetchOnlineHttpDate().then((serverTime) {
      if (serverTime != null && mounted) {
        _settingsProvider.load(applyLaunchHideBalance: false);
      }
    });
    if (activeBiz != null) {
      _settingsProvider.syncWithAllAdmin(
        businessName: activeBiz.nama,
        waNumber: activeBiz.noWa,
      );
    }
  }

  Future<void> _reloadAllAfterRestore() async {
    await _settingsProvider.load(applyLaunchHideBalance: false);
    await _businessProvider.init();
    final activeBiz = _businessProvider.activeBusiness;
    if (activeBiz != null) {
      await Future.wait<void>(<Future<void>>[
        _cashbookProvider.refreshAll(activeBiz.id),
        _debtProvider.refreshAll(activeBiz.id),
        _productReceiptProvider.refreshAll(activeBiz.id),
        _reportProvider.refreshAll(activeBiz),
      ]);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (pausedAt != null) {
        _checkAutoLockOnResume(pausedAt);
      }
    }
  }

  Future<void> _checkAutoLockOnResume(DateTime pausedAt) async {
    final timeout = _settingsProvider.autoLockTimeout;
    final requiredDuration = timeout.duration;
    if (requiredDuration == null) return;
    final elapsed = DateTime.now().difference(pausedAt);
    if (elapsed < requiredDuration) return;
    final pinEnabled = await _appLockService.isPinEnabled();
    final bioEnabled = await _appLockService.isBiometricEnabled();
    if (!mounted || !pinEnabled) return;
    if (!_isLocked) {
      setState(() {
        _isLocked = true;
        _biometricEnabledForUnlock = bioEnabled;
        _lockGeneration++;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscriptionService.dispose();
    _undoController.dispose();
    _settingsProvider.dispose();
    _businessProvider.dispose();
    _cashbookProvider.dispose();
    _debtProvider.dispose();
    _productReceiptProvider.dispose();
    _reportProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        Provider<AppDatabase>.value(value: _appDb),
        Provider<AppLockService>.value(value: _appLockService),
        Provider<BackupService>.value(value: _backupService),
        Provider<GoogleDriveBackupService>.value(value: _driveService),
        Provider<LicenseService>.value(value: _licenseService),
        Provider<CustomerSyncService>.value(value: _customerSyncService),
        Provider<SubscriptionService>.value(value: _subscriptionService),
        Provider<AppRefreshCoordinator>.value(value: _refreshCoordinator),
        Provider<UndoController>.value(value: _undoController),
        ChangeNotifierProvider<SettingsLicenseProvider>.value(
          value: _settingsProvider,
        ),
        ChangeNotifierProvider<BusinessProvider>.value(
          value: _businessProvider,
        ),
        ChangeNotifierProvider<CashbookProvider>.value(
          value: _cashbookProvider,
        ),
        ChangeNotifierProvider<DebtProvider>.value(
          value: _debtProvider,
        ),
        ChangeNotifierProvider<ProductReceiptProvider>.value(
          value: _productReceiptProvider,
        ),
        ChangeNotifierProvider<ReportProvider>.value(
          value: _reportProvider,
        ),
      ],
      child: Consumer<SettingsLicenseProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'BON UMKM',
            debugShowCheckedModeBanner: false,
            theme: BonTheme.light(cardOpacity: settings.effectiveCardOpacity),
            darkTheme: BonTheme.dark(
              cardOpacity: settings.effectiveCardOpacity,
            ),
            themeMode: settings.themeMode,
            home: const _RootGate(),
            builder: (context, child) {
              return Stack(
                children: <Widget>[
                  child ?? const SizedBox.shrink(),
                  if (_isLocked)
                    Positioned.fill(
                      child: AppLockScreen(
                        key: ValueKey<int>(_lockGeneration),
                        mode: AppLockMode.unlock,
                        appLockService: _appLockService,
                        enableBiometricButton: _biometricEnabledForUnlock,
                        autoTriggerBiometric: _biometricEnabledForUnlock,
                        onUnlocked: () {
                          if (mounted) {
                            setState(() => _isLocked = false);
                          }
                        },
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<BusinessProvider, bool>(
      (p) => p.isLoading,
    );
    final needsOnboarding = context.select<BusinessProvider, bool>(
      (p) => p.needsOnboarding,
    );

    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: BonColors.emeraldStart),
        ),
      );
    }
    if (needsOnboarding) {
      return const OnboardingScreen();
    }
    return const MainShellScreen();
  }
}
