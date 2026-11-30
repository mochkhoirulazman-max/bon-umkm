import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';

import '../../core/constants/build_flags.dart';
import '../../core/theme/bon_colors.dart';
import '../../core/widgets/bon_card.dart';
import '../../providers/business_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../../services/subscription_service.dart';
import '../../services/whatsapp_service.dart';
import 'widgets/paywall_direct_section.dart';
import 'widgets/paywall_play_section.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({
    super.key,
    this.highlightFeature,
    this.reason,
  });

  final String? highlightFeature;
  final String? reason;

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  static const List<({String id, String title, String price, String badge})>
      _plans = <({String id, String title, String price, String badge})>[
    (
      id: SubscriptionService.productMonthly,
      title: 'PRO Bulanan',
      price: 'Rp 19.000 / bulan',
      badge: 'Fleksibel',
    ),
    (
      id: SubscriptionService.productYearly,
      title: 'PRO Tahunan',
      price: 'Rp 149.000 / tahun',
      badge: 'Pilihan Utama + Trial 14 Hari',
    ),
    (
      id: SubscriptionService.productLifetime,
      title: 'PRO Sekali Bayar',
      price: 'Rp 349.000 sekali bayar',
      badge: 'Bebas Langganan',
    ),
  ];

  final TextEditingController _codeCtrl = TextEditingController();
  String _selectedPlanId = SubscriptionService.productYearly;
  List<ProductDetails> _storeProducts = const <ProductDetails>[];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (kIsPlayStoreBuild) {
      _loadPlayProducts();
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPlayProducts() async {
    final sub = context.read<SubscriptionService>();
    final items = await sub.loadProducts();
    if (!mounted) return;
    setState(() => _storeProducts = items);
  }

  Future<void> _activateTrial() async {
    setState(() => _busy = true);
    final err = await context.read<SettingsLicenseProvider>().activateTrial14Days();
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Uji Coba Gratis BON PRO 14 Hari berhasil diaktifkan!'),
      ),
    );
  }

  Future<void> _buyPlayPlan() async {
    setState(() => _busy = true);
    try {
      await context.read<SubscriptionService>().buyProduct(_selectedPlanId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restorePlayPurchases() async {
    setState(() => _busy = true);
    try {
      await context.read<SubscriptionService>().restorePurchases();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permintaan pemulihan pembelian dikirim ke Google Play.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Bad state: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestWaActivation() async {
    final settings = context.read<SettingsLicenseProvider>();
    final biz = context.read<BusinessProvider>().activeBusiness;
    final selected = _plans.firstWhere((p) => p.id == _selectedPlanId);
    final msg = 'Halo Admin DIGITAL APPS,\n'
        'Saya ingin mengaktifkan BON PRO:\n'
        '• Paket: ${selected.title} (${selected.price})\n'
        '• Nama Usaha: ${biz?.nama ?? '-'}\n'
        '• Device ID: ${settings.deviceId}\n'
        'Berikut saya lampirkan bukti pembayaran DANA/QRIS.';
    final ok = await WhatsAppService.openWhatsAppChat(
      phone: '6282130678956',
      message: msg,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesan disalin ke clipboard. Buka WhatsApp secara manual.'),
        ),
      );
    }
  }

  Future<void> _requestDeviceTransfer() async {
    final settings = context.read<SettingsLicenseProvider>();
    final biz = context.read<BusinessProvider>().activeBusiness;
    final msg = 'Halo Admin DIGITAL APPS,\n'
        'Saya ganti HP dan ingin memindahkan lisensi BON PRO:\n'
        '• Nama Usaha: ${biz?.nama ?? '-'}\n'
        '• Device ID Baru: ${settings.deviceId}';
    final ok = await WhatsAppService.openWhatsAppChat(
      phone: '6282130678956',
      message: msg,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesan pindah lisensi disalin ke clipboard.'),
        ),
      );
    }
  }

  Future<void> _activateDirectCode() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan kode lisensi BONPRO terlebih dahulu.')),
      );
      return;
    }
    setState(() => _busy = true);
    final res = await context.read<SettingsLicenseProvider>().activateLicenseCode(
      code,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.isValid
              ? 'BON PRO berhasil diaktifkan (${res.plan})!'
              : res.errorMessage,
        ),
      ),
    );
  }

  Future<void> _restoreFromAllAdmin() async {
    final biz = context.read<BusinessProvider>().activeBusiness;
    setState(() => _busy = true);
    final res = await context.read<SettingsLicenseProvider>().syncWithAllAdmin(
      businessName: biz?.nama ?? 'Usaha Saya',
      waNumber: biz?.noWa ?? '',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    final hasAccess = context.read<SettingsLicenseProvider>().hasProAccess;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res == null
              ? 'Server sinkronisasi belum aktif atau sedang offline.'
              : hasAccess
              ? 'Lisensi perangkat berhasil dipulihkan!'
              : 'Belum ada lisensi PRO aktif untuk Device ID ini.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsLicenseProvider>();
    final state = settings.licenseState;
    final selectedPlan = _plans.firstWhere((p) => p.id == _selectedPlanId);
    final textSecondary = BonColors.textSecondaryOf(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Upgrade BON PRO')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: <Widget>[
          if (widget.highlightFeature != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BonCard(
                color: BonColors.proCrownStart.withValues(alpha: 0.12),
                borderColor: BonColors.proCrownStart.withValues(alpha: 0.45),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: BonColors.proCrownEnd,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.reason ??
                            'Fitur "${widget.highlightFeature}" tersedia untuk pengguna BON PRO.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (state.isClockTampered)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BonCard(
                color: BonColors.expense.withValues(alpha: 0.1),
                borderColor: BonColors.expense.withValues(alpha: 0.45),
                child: Text(
                  state.clockWarning,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: BonColors.expense,
                  ),
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: BonColors.crownGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.activeTierLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Buka Multi-Usaha, Multi-Dompet, Printer Thermal 58/80mm, Scan Barcode, Neraca, Pajak/KUR PDF, Excel Multi-Sheet & Auto-Backup Drive.',
                  style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
          if (!state.hasProAccess && !state.hasUsedTrial) ...<Widget>[
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : _activateTrial,
                style: ElevatedButton.styleFrom(
                  backgroundColor: BonColors.emeraldStart,
                ),
                icon: const Icon(Icons.bolt_rounded),
                label: const Text('Mulai Uji Coba Gratis 14 Hari'),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Pilih Paket BON PRO',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ..._plans.map((plan) {
            final selected = _selectedPlanId == plan.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: BonCard(
                onTap: () => setState(() => _selectedPlanId = plan.id),
                borderColor: selected ? BonColors.proCrownStart : null,
                color: selected
                    ? BonColors.proCrownStart.withValues(alpha: 0.08)
                    : null,
                child: Row(
                  children: <Widget>[
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selected ? BonColors.proCrownEnd : textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            plan.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            plan.badge,
                            style: TextStyle(fontSize: 11, color: textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      plan.price,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: BonColors.proCrownEnd,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          if (kIsPlayStoreBuild)
            PaywallPlaySection(
              selectedPlanId: _selectedPlanId,
              storeProducts: _storeProducts,
              busy: _busy,
              onBuyPlan: _buyPlayPlan,
              onRestorePurchases: _restorePlayPurchases,
            )
          else
            PaywallDirectSection(
              deviceId: state.deviceId,
              selectedPlanLabel: selectedPlan.title,
              selectedPriceLabel: selectedPlan.price,
              codeController: _codeCtrl,
              busy: _busy,
              onRequestWaCode: _requestWaActivation,
              onActivateCode: _activateDirectCode,
              onTransferDevice: _requestDeviceTransfer,
              onRestoreFromCloud: _restoreFromAllAdmin,
            ),
        ],
      ),
    );
  }
}
