import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/bon_colors.dart';
import '../../core/theme/bon_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_helper.dart';
import '../../core/widgets/bon_card.dart';
import '../../core/widgets/spotlight_guide.dart';
import '../../data/models/opname.dart';
import '../../data/models/wallet.dart';
import '../../providers/business_provider.dart';
import '../../providers/cashbook_provider.dart';
import '../../providers/settings_license_provider.dart';
import 'widgets/cash_opname_widgets.dart';

class CashOpnameScreen extends StatefulWidget {
  const CashOpnameScreen({super.key});

  @override
  State<CashOpnameScreen> createState() => _CashOpnameScreenState();
}

class _CashOpnameScreenState extends State<CashOpnameScreen> {
  static const String _tourKey = 'cash_opname';

  final Map<int, int> _counts = <int, int>{
    for (final d in AppConstants.opnameDenominations) d: 0,
  };
  final Map<int, TextEditingController> _controllers =
      <int, TextEditingController>{};
  final TextEditingController _noteCtrl = TextEditingController();

  final GlobalKey _summaryCardKey = GlobalKey();
  final GlobalKey _denomsKey = GlobalKey();
  final GlobalKey _saveBtnKey = GlobalKey();

  String? _selectedWalletId;
  bool _createAdjustment = true;
  bool _isSaving = false;
  List<CashOpname> _history = <CashOpname>[];

  @override
  void initState() {
    super.initState();
    for (final d in AppConstants.opnameDenominations) {
      _controllers[d] = TextEditingController(text: '0');
    }
    final wallets = context.read<CashbookProvider>().wallets;
    final cashWallets =
        wallets.where((w) => w.tipe == WalletType.tunai).toList();
    if (cashWallets.isNotEmpty) {
      _selectedWalletId = cashWallets.first.id;
    } else if (wallets.isNotEmpty) {
      _selectedWalletId = wallets.first.id;
    }
    _loadHistory();
    Future<void>.delayed(const Duration(milliseconds: 380), () {
      if (!mounted) return;
      final settings = context.read<SettingsLicenseProvider>();
      if (!settings.hasSeenTour(_tourKey)) {
        _showTour();
      }
    });
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _noteCtrl.dispose();
    super.dispose();
  }

  void _showTour() {
    final settings = context.read<SettingsLicenseProvider>();
    SpotlightGuide.show(
      context,
      steps: <SpotlightStep>[
        SpotlightStep(
          targetKey: _summaryCardKey,
          title: 'Bandingkan Saldo Sistem vs Fisik',
          description:
              'Pastikan uang tunai di laci cocok dengan catatan aplikasi saat tutup toko setiap hari.',
        ),
        SpotlightStep(
          targetKey: _denomsKey,
          title: 'Hitung per Lembaran & Koin',
          description:
              'Cukup isi jumlah lembar pecahan Rp 100.000 s/d Rp 500, total fisik terhitung otomatis.',
        ),
        SpotlightStep(
          targetKey: _saveBtnKey,
          title: 'Simpan & Sesuaikan Kas',
          description:
              'Jika ada selisih, BON dapat membuat jurnal penyesuaian resmi yang tercatat di Audit Log.',
        ),
      ],
      onCompleted: () => settings.markTourSeen(_tourKey),
      onSkipAll: () => settings.markAllToursSeen(),
    );
  }

  Future<void> _loadHistory() async {
    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;
    final list =
        await context.read<CashbookProvider>().getOpnameHistory(bizId);
    if (!mounted) return;
    setState(() => _history = list);
  }

  int get _totalFisik {
    var sum = 0;
    for (final entry in _counts.entries) {
      sum += entry.key * entry.value;
    }
    return sum;
  }

  void _setCount(int denom, int nextQty) {
    final safe = nextQty < 0 ? 0 : nextQty;
    setState(() {
      _counts[denom] = safe;
      _controllers[denom]?.text = safe.toString();
    });
  }

  Future<void> _saveOpname() async {
    if (_selectedWalletId == null) return;
    final bizId = context.read<BusinessProvider>().activeBusiness?.id;
    if (bizId == null) return;

    setState(() => _isSaving = true);
    try {
      final result = await context.read<CashbookProvider>().saveCashOpname(
        businessId: bizId,
        walletId: _selectedWalletId!,
        tanggalLokal: DateHelper.toLocalDateKey(DateTime.now()),
        counts: Map<int, int>.from(_counts),
        createAdjustment: _createAdjustment,
        catatan: _noteCtrl.text,
      );
      await _loadHistory();
      if (!mounted) return;
      final statusMsg = result.selisih == 0
          ? 'Cash Opname Cocok! Selisih Rp 0.'
          : 'Opname tersimpan (Selisih ${CurrencyFormatter.formatRp(result.selisih, showSign: true)}).';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(statusMsg)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal simpan opname: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = context.watch<CashbookProvider>().wallets;
    final selectedWallet =
        wallets.where((w) => w.id == _selectedWalletId).toList();
    final saldoSistem =
        selectedWallet.isNotEmpty ? selectedWallet.first.saldoAkhir : 0;
    final totalFisik = _totalFisik;
    final isMatched = (totalFisik - saldoSistem) == 0;
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cash Opname Tutup Warung'),
        actions: <Widget>[
          IconButton(
            onPressed: _showTour,
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: 'Panduan Cash Opname',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: <Widget>[
          if (wallets.isNotEmpty)
            DropdownButtonFormField<String>(
              initialValue: _selectedWalletId,
              decoration:
                  const InputDecoration(labelText: 'Dompet yang Dihitung'),
              items: wallets
                  .map(
                    (w) => DropdownMenuItem(
                      value: w.id,
                      child: Text(
                        '${w.nama} (${CurrencyFormatter.formatRp(w.saldoAkhir)})',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedWalletId = v),
            ),
          const SizedBox(height: 12),
          OpnameSummaryCard(
            key: _summaryCardKey,
            saldoSistem: saldoSistem,
            totalFisik: totalFisik,
          ),
          const SizedBox(height: 14),
          Text(
            'Hitung Lembaran / Koin Fisik',
            key: _denomsKey,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...AppConstants.opnameDenominations.map((denom) {
            final qty = _counts[denom] ?? 0;
            final subtotal = denom * qty;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: BonCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 98,
                      child: Text(
                        CurrencyFormatter.formatRp(denom),
                        style: BonTheme.moneyStyle(
                          const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _setCount(denom, qty - 1),
                      icon: const Icon(Icons.remove_circle_outline, size: 22),
                      visualDensity: VisualDensity.compact,
                    ),
                    SizedBox(
                      width: 56,
                      child: TextField(
                        controller: _controllers[denom],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (v) {
                          setState(() {
                            _counts[denom] = int.tryParse(v) ?? 0;
                          });
                        },
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 6),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _setCount(denom, qty + 1),
                      icon: const Icon(
                        Icons.add_circle_outline,
                        size: 22,
                        color: BonColors.emeraldStart,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    Expanded(
                      child: Text(
                        CurrencyFormatter.formatRp(subtotal),
                        textAlign: TextAlign.end,
                        style: BonTheme.moneyStyle(
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          if (!isMatched)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Buat Jurnal Penyesuaian Resmi',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Menyamakan saldo sistem dengan uang fisik di laci',
                style: TextStyle(fontSize: 12),
              ),
              value: _createAdjustment,
              onChanged: (v) => setState(() => _createAdjustment = v ?? true),
            ),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(
              hintText: 'Catatan tutup kas (opsional)',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            key: _saveBtnKey,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveOpname,
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Simpan Hasil Cash Opname'),
            ),
          ),
          if (_history.isNotEmpty) OpnameHistoryList(history: _history),
        ],
      ),
    );
  }
}
