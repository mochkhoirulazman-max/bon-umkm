import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/bon_colors.dart';
import '../../core/widgets/crown_badge_button.dart';
import '../../core/widgets/undo_overlay.dart';
import '../../data/models/app_settings_models.dart';
import '../../providers/business_provider.dart';
import '../../providers/settings_license_provider.dart';
import '../../providers/undo_controller.dart';
import '../home/home_screen.dart';
import '../kasbon/kasbon_screen.dart';
import '../laporan/laporan_screen.dart';
import '../settings/settings_screen.dart';
import '../usaha/business/multi_business_sheet.dart';
import '../usaha/usaha_hub_screen.dart';
import 'quick_action_sheet.dart';
import 'widgets/floating_bottom_bar.dart';
import 'widgets/wallpaper_background.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late final PageController _pageController;
  late final List<ValueNotifier<int>> _tourTriggers;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _tourTriggers = List<ValueNotifier<int>>.generate(
      4,
      (_) => ValueNotifier<int>(0),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final trigger in _tourTriggers) {
      trigger.dispose();
    }
    super.dispose();
  }

  void _selectTab(int index) {
    context.read<SettingsLicenseProvider>().triggerLightHaptic();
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
    final wallpaperPreset = context.select<SettingsLicenseProvider, WallpaperPreset>(
      (p) => p.wallpaperPreset,
    );
    final customWallpaperPath = context.select<SettingsLicenseProvider, String?>(
      (p) => p.customWallpaperPath,
    );
    final undoController = context.read<UndoController>();

    return Scaffold(
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: WallpaperBackground(
              preset: wallpaperPreset,
              customPhotoPath: customWallpaperPath,
            ),
          ),
          SafeArea(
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
                        children: <Widget>[
                          HomeScreen(
                            isActiveTab: _currentIndex == 0,
                            tourTrigger: _tourTriggers[0],
                          ),
                          KasbonScreen(
                            isActiveTab: _currentIndex == 1,
                            tourTrigger: _tourTriggers[1],
                          ),
                          UsahaHubScreen(
                            isActiveTab: _currentIndex == 2,
                            tourTrigger: _tourTriggers[2],
                          ),
                          LaporanScreen(
                            isActiveTab: _currentIndex == 3,
                            tourTrigger: _tourTriggers[3],
                          ),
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
                    child: FloatingBottomBar(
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
        ],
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
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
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
              size: 21,
            ),
            tooltip: hideBalance ? 'Tampilkan Saldo' : 'Sembunyikan Saldo',
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: () {
              _tourTriggers[_currentIndex].value++;
            },
            icon: const Icon(Icons.help_outline_rounded, size: 21),
            tooltip: 'Panduan Halaman Ini',
            visualDensity: VisualDensity.compact,
          ),
          CrownBadgeButton(isPro: isPro, onTap: _showProPreviewDialog),
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined, size: 21),
            tooltip: 'Pengaturan',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
