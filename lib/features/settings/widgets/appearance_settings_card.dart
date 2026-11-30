import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../core/utils/image_storage_helper.dart';
import '../../../core/widgets/bon_card.dart';
import '../../../data/models/app_settings_models.dart';
import '../../../providers/settings_license_provider.dart';

class AppearanceSettingsCard extends StatelessWidget {
  const AppearanceSettingsCard({super.key});

  Future<void> _pickWallpaperPhoto(BuildContext context) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1440,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return;
    final savedPath = await ImageStorageHelper.saveWallpaperPhoto(picked.path);
    if (!context.mounted) return;
    await context.read<SettingsLicenseProvider>().setCustomWallpaper(savedPath);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Wallpaper galeri diterapkan.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsLicenseProvider>();
    final textSecondary = BonColors.textSecondaryOf(context);
    final hasBackdropStyle = settings.wallpaperPreset != WallpaperPreset.clean;

    return BonCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text(
              'Mode Malam (Midnight Emerald)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Nyaman untuk pembukuan malam hari'),
            value: settings.isDarkMode,
            onChanged: settings.setDarkMode,
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.visibility_off_outlined),
            title: const Text(
              'Mode Privasi Saldo Saat Ini',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Samarkan nominal menjadi Rp •••••••'),
            value: settings.hideBalance,
            onChanged: (_) => settings.toggleHideBalance(),
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.lock_clock_outlined),
            title: const Text(
              'Sembunyikan Saldo Saat Buka App',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Otomatis mask saldo tiap membuka BON'),
            value: settings.defaultHideBalanceOnLaunch,
            onChanged: settings.setDefaultHideBalanceOnLaunch,
          ),
          const Divider(height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.vibration_rounded),
            title: const Text(
              'Getaran Halus (Haptic Feedback)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Umpan balik sentuh saat navigasi & tombol'),
            value: settings.hapticEnabled,
            onChanged: settings.setHapticEnabled,
          ),
          const Divider(height: 16),
          const Text(
            'Latar Belakang & Wallpaper',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              ...WallpaperPreset.values
                  .where((p) => p != WallpaperPreset.customPhoto)
                  .map((preset) {
                final selected = settings.wallpaperPreset == preset;
                return ChoiceChip(
                  label: Text(preset.label),
                  selected: selected,
                  onSelected: (_) => settings.setWallpaperPreset(preset),
                );
              }),
              ActionChip(
                avatar: const Icon(Icons.photo_library_outlined, size: 16),
                label: Text(
                  settings.wallpaperPreset == WallpaperPreset.customPhoto
                      ? 'Foto Galeri ✓'
                      : 'Pilih Foto Galeri',
                ),
                onPressed: () => _pickWallpaperPhoto(context),
              ),
            ],
          ),
          if (hasBackdropStyle) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text(
                    'Kepekatan Kartu di Atas Wallpaper',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${(settings.cardOpacity * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
            Slider(
              value: settings.cardOpacity,
              min: 0.75,
              max: 1.0,
              divisions: 5,
              activeColor: BonColors.emeraldStart,
              onChanged: settings.setCardOpacity,
            ),
          ],
        ],
      ),
    );
  }
}
