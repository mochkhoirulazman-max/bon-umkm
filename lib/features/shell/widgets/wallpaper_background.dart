import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/bon_colors.dart';
import '../../../data/models/app_settings_models.dart';

class WallpaperBackground extends StatelessWidget {
  const WallpaperBackground({
    super.key,
    required this.preset,
    this.customPhotoPath,
  });

  final WallpaperPreset preset;
  final String? customPhotoPath;

  @override
  Widget build(BuildContext context) {
    if (preset == WallpaperPreset.clean) {
      return const SizedBox.shrink();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (preset == WallpaperPreset.customPhoto &&
        customPhotoPath != null &&
        customPhotoPath!.isNotEmpty) {
      final overlayColor = BonColors.canvasOf(context).withValues(
        alpha: isDark ? 0.72 : 0.68,
      );
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image(
            image: ResizeImage(
              FileImage(File(customPhotoPath!)),
              width: 1080,
            ),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
          DecoratedBox(
            decoration: BoxDecoration(color: overlayColor),
          ),
        ],
      );
    }

    final colors = _gradientColors(preset, isDark);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
    );
  }

  List<Color> _gradientColors(WallpaperPreset p, bool isDark) {
    switch (p) {
      case WallpaperPreset.mintMist:
        return isDark
            ? const <Color>[Color(0xFF0A1916), Color(0xFF0B111E)]
            : const <Color>[Color(0xFFE0F7EE), Color(0xFFF6F9F8)];
      case WallpaperPreset.warmSand:
        return isDark
            ? const <Color>[Color(0xFF1A1610), Color(0xFF0B111E)]
            : const <Color>[Color(0xFFFEF3E2), Color(0xFFF8F9FA)];
      case WallpaperPreset.oceanBreeze:
        return isDark
            ? const <Color>[Color(0xFF0C1829), Color(0xFF0B111E)]
            : const <Color>[Color(0xFFE0F2FE), Color(0xFFF6F9F8)];
      case WallpaperPreset.clean:
      case WallpaperPreset.customPhoto:
        return isDark
            ? const <Color>[BonColors.canvasDark, BonColors.canvasDark]
            : const <Color>[BonColors.canvasLight, BonColors.canvasLight];
    }
  }
}
