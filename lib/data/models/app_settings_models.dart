enum AutoLockTimeout {
  immediate('IMMEDIATE', 'Segera saat keluar', Duration.zero),
  oneMinute('ONE_MIN', 'Setelah 1 menit', Duration(minutes: 1)),
  fiveMinutes('FIVE_MIN', 'Setelah 5 menit', Duration(minutes: 5)),
  off('OFF', 'Mati', null);

  const AutoLockTimeout(this.code, this.label, this.duration);

  final String code;
  final String label;
  final Duration? duration;

  static AutoLockTimeout fromCode(String? code) {
    return AutoLockTimeout.values.firstWhere(
      (e) => e.code == code,
      orElse: () => AutoLockTimeout.oneMinute,
    );
  }
}

enum WallpaperPreset {
  clean('CLEAN', 'Bersih Standar'),
  mintMist('MINT_MIST', 'Gradasi Mint'),
  warmSand('WARM_SAND', 'Krem Hangat'),
  oceanBreeze('OCEAN_BREEZE', 'Biru Tenang'),
  customPhoto('CUSTOM_PHOTO', 'Foto Galeri');

  const WallpaperPreset(this.code, this.label);

  final String code;
  final String label;

  static WallpaperPreset fromCode(String? code) {
    return WallpaperPreset.values.firstWhere(
      (e) => e.code == code,
      orElse: () => WallpaperPreset.clean,
    );
  }
}
