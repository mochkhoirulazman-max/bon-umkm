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

class LicenseStatusSnapshot {
  const LicenseStatusSnapshot({
    this.deviceId = '',
    this.proPlan = 'free',
    this.isPro = false,
    this.hasUsedTrial = false,
    this.trialStartedAt,
    this.trialExpiresAt,
    this.proExpiresAt,
    this.isRevoked = false,
    this.isClockTampered = false,
    this.clockWarning = '',
    this.licenseCode,
  });

  final String deviceId;
  final String proPlan;
  final bool isPro;
  final bool hasUsedTrial;
  final String? trialStartedAt;
  final String? trialExpiresAt;
  final String? proExpiresAt;
  final bool isRevoked;
  final bool isClockTampered;
  final String clockWarning;
  final String? licenseCode;

  bool get isTrialActive {
    if (isRevoked || isClockTampered) return false;
    final exp = DateTime.tryParse(trialExpiresAt ?? '')?.toUtc();
    if (exp == null) return false;
    return exp.isAfter(DateTime.now().toUtc());
  }

  int get trialDaysRemaining {
    if (!isTrialActive) return 0;
    final exp = DateTime.tryParse(trialExpiresAt ?? '')?.toUtc();
    if (exp == null) return 0;
    final diff = exp.difference(DateTime.now().toUtc());
    return diff.inDays + (diff.inHours % 24 > 0 ? 1 : 0);
  }

  bool get hasProAccess {
    if (isRevoked) return false;
    if (isPro) {
      if (proPlan == 'bon_pro_lifetime') return true;
      if (isClockTampered) return false;
      final exp = DateTime.tryParse(proExpiresAt ?? '')?.toUtc();
      if (exp == null || exp.isAfter(DateTime.now().toUtc())) return true;
    }
    return isTrialActive;
  }

  String get activeTierLabel {
    if (isRevoked) return 'Lisensi Dinonaktifkan';
    if (isClockTampered && (isPro || hasUsedTrial)) {
      return 'Perlu Sinkron Waktu';
    }
    if (isPro) {
      switch (proPlan) {
        case 'bon_pro_lifetime':
          return 'BON PRO Selamanya';
        case 'bon_pro_monthly':
          return 'BON PRO Bulanan';
        case 'bon_pro_yearly':
        default:
          return 'BON PRO Tahunan';
      }
    }
    if (isTrialActive) {
      return 'Uji Coba PRO ($trialDaysRemaining hari lagi)';
    }
    return 'Gratis (Starter)';
  }
}
