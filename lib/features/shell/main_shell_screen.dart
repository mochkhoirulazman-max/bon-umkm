import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/widgets/crown_badge_button.dart';
import '../../core/widgets/undo_overlay.dart';
import '../../providers/business_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../../providers/undo_controller.dart';
import '../home/home_screen.dart';
import '../kasbon/kasbon_screen.dart';
import '../laporan/laporan_screen.dart';
import '../settings/settings_sheet.dart';
import '../usaha/business/multi_business_sheet.dart';
import '../usaha/usaha_hub_screen.dart';
import 'quick_action_sheet.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  void _showProPreviewDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: <Widget>[
            Icon(Icons.workspace_premium_rounded, color: BonColors.proCrownStart),
            SizedBox(width: 8),
            Text('BON PRO'),
          ],
        ),
        content: const Text(
          'Paket BON PRO (Multi-Usaha, Nota tanpa watermark, Printer Thermal '
          'Bluetooth, Ekspor PDF KUR & Excel, Auto-Backup Drive) akan hadir '
          'lengkap di Fase 5.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bizName = context.select<BusinessProvider, String>(
      (p) => p.activeBusiness?.nama ?? 'Usaha Saya',
    );
    final bizSubtitle = context.select<BusinessProvider, String>(
      (p) => p.activeBusiness?.jenisUsaha.label ?? '',
    );
    final hideBalance = context.select<SettingsLicenseProvider, bool>(
      (p) => p.hideBalance,
    );
    final isPro = context.select<SettingsLicenseProvider, bool>(
      (p) => p.isPro,
    );
    final activeOperator = context.select<SettingsLicenseProvider, String>(
      (p) => p.activeOperator,
    );
    final undoController = context.read<UndoController>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                _buildTopHeader(
                  context,
                  bizName: bizName,
                  bizSubtitle: bizSubtitle,
                  activeOperator: activeOperator,
                  hideBalance: hideBalance,
                  isPro: isPro,
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                    },
                    children: const <Widget>[
                      HomeScreen(),
                      KasbonScreen(),
                      UsahaHubScreen(),
                      LaporanScreen(),
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 92,
              child: UndoOverlay(controller: undoController),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: _FloatingBottomBar(
                  currentIndex: _currentIndex,
                  onSelectTab: _selectTab,
                  onCenterAction: () => QuickActionSheet.show(
                    context,
                    onNavigateTab: _selectTab,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(
    BuildContext context, {
    required String bizName,
    required String bizSubtitle,
    required String activeOperator,
    required bool hideBalance,
    required bool isPro,
  }) {
    final textSecondary = BonColors.textSecondaryOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: InkWell(
              onTap: () => MultiBusinessSheet.show(context),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: BonColors.primaryGradient,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                bizName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                          ],
                        ),
                        if (bizSubtitle.isNotEmpty)
                          Text(
                            '$bizSubtitle • $activeOperator',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: textSecondary),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              context.read<SettingsLicenseProvider>().toggleHideBalance();
            },
            icon: Icon(
              hideBalance
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 22,
            ),
            tooltip: hideBalance ? 'Tampilkan Saldo' : 'Sembunyikan Saldo',
          ),
          CrownBadgeButton(isPro: isPro, onTap: _showProPreviewDialog),
          IconButton(
            onPressed: () => SettingsSheet.show(context),
            icon: const Icon(Icons.settings_outlined, size: 22),
            tooltip: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}

class _FloatingBottomBar extends StatelessWidget {
  const _FloatingBottomBar({
    required this.currentIndex,
    required this.onSelectTab,
    required this.onCenterAction,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onCenterAction;

  @override
  Widget build(BuildContext context) {
    final surface = BonColors.cardOf(context);
    final border = BonColors.borderOf(context);

    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          _NavTabItem(
            icon: Icons.account_balance_wallet_rounded,
            label: 'Beranda',
            selected: currentIndex == 0,
            onTap: () => onSelectTab(0),
          ),
          _NavTabItem(
            icon: Icons.menu_book_rounded,
            label: 'Kasbon',
            selected: currentIndex == 1,
            onTap: () => onSelectTab(1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: InkWell(
              onTap: onCenterAction,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 52,
                height: 48,
                decoration: BoxDecoration(
                  gradient: BonColors.primaryGradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: BonColors.emeraldStart.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
          _NavTabItem(
            icon: Icons.storefront_rounded,
            label: 'Usaha',
            selected: currentIndex == 2,
            onTap: () => onSelectTab(2),
          ),
          _NavTabItem(
            icon: Icons.bar_chart_rounded,
            label: 'Laporan',
            selected: currentIndex == 3,
            onTap: () => onSelectTab(3),
          ),
        ],
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textSecondary = BonColors.textSecondaryOf(context);
    final color = selected ? BonColors.emeraldStart : textSecondary;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
