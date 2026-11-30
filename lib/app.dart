import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/bon_colors.dart';
import 'core/theme/bon_theme.dart';
import 'data/database/app_database.dart';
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
import 'features/shell/main_shell_screen.dart';
import 'providers/business_provider.dart';
import 'providers/cashbook_provider.dart';
import 'providers/debt_provider.dart';
import 'providers/product_receipt_provider.dart';
import 'providers/report_provider.dart';
import 'providers/settings_license_provider.dart';
import 'providers/undo_controller.dart';

class BonApp extends StatefulWidget {
  const BonApp({super.key});

  @override
  State<BonApp> createState() => _BonAppState();
}

class _BonAppState extends State<BonApp> {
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

  late final UndoController _undoController;
  late final SettingsLicenseProvider _settingsProvider;
  late final BusinessProvider _businessProvider;
  late final CashbookProvider _cashbookProvider;
  late final DebtProvider _debtProvider;
  late final ProductReceiptProvider _productReceiptProvider;
  late final ReportProvider _reportProvider;

  @override
  void initState() {
    super.initState();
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

    _undoController = UndoController();
    _settingsProvider = SettingsLicenseProvider(_businessRepo);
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
  }

  @override
  void dispose() {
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
      providers: <ChangeNotifierProvider<dynamic>>[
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
      child: Provider<UndoController>.value(
        value: _undoController,
        child: Consumer<SettingsLicenseProvider>(
          builder: (context, settings, _) {
            return MaterialApp(
              title: 'BON UMKM',
              debugShowCheckedModeBanner: false,
              theme: BonTheme.light(),
              darkTheme: BonTheme.dark(),
              themeMode: settings.themeMode,
              home: const _RootGate(),
            );
          },
        ),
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
