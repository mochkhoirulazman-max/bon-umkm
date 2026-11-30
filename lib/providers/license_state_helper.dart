import '../data/models/app_settings_models.dart';
import '../data/repositories/business_repo.dart';
import '../services/customer_sync_service.dart';
import '../services/license_service.dart';

class LicenseStateHelper {
  LicenseStateHelper(
    this._businessRepo,
    this._licenseService,
    this._syncService,
  );

  final BusinessRepository _businessRepo;
  final LicenseService _licenseService;
  final CustomerSyncService _syncService;

  Future<LicenseStatusSnapshot> loadSnapshot() async {
    final deviceId = await _licenseService.getOrCreateDeviceId();
    await _businessRepo.setSetting('device_id', deviceId);

    final clock = await _licenseService.checkAndUpdateClock();
    final secure = await _licenseService.readSecureEntitlements();

    final dbIsPro = await _businessRepo.getSetting('is_pro');
    final dbPlan = await _businessRepo.getSetting('pro_plan');
    final dbProExp = await _businessRepo.getSetting('pro_expires_at');
    final dbCode = await _businessRepo.getSetting('license_code');
    final dbTrialUsed = await _businessRepo.getSetting('has_used_trial');
    final dbTrialStart = await _businessRepo.getSetting('trial_started_at');
    final dbTrialExp = await _businessRepo.getSetting('trial_expires_at');
    final dbRevoked = await _businessRepo.getSetting('is_revoked');

    final stickyTrialUsed =
        secure.hasUsedTrial || dbTrialUsed == '1' || dbTrialUsed == 'true';
    final startedAt = secure.startedAt ?? dbTrialStart;
    final trialExpiresAt = secure.expiresAt ?? dbTrialExp;
    final code = (secure.licenseCode != null && secure.licenseCode!.isNotEmpty)
        ? secure.licenseCode
        : dbCode;

    if (stickyTrialUsed && dbTrialUsed != '1') {
      await _businessRepo.setSetting('has_used_trial', '1');
    }
    if (stickyTrialUsed && !secure.hasUsedTrial) {
      await _licenseService.markTrialUsedSticky();
    }

    var isPro = dbIsPro == '1' || dbIsPro == 'true';
    var plan = (dbPlan != null && dbPlan.isNotEmpty) ? dbPlan : 'free';
    var proExpiresAt = dbProExp;

    if (code != null && code.isNotEmpty) {
      final verified = await LicenseService.verifyLicenseCode(
        rawCode: code,
        currentDeviceId: deviceId,
      );
      if (verified.isValid) {
        isPro = true;
        plan = verified.plan ?? plan;
        proExpiresAt = verified.expiresAt?.toIso8601String() ?? proExpiresAt;
      } else {
        isPro = false;
      }
    }

    return LicenseStatusSnapshot(
      deviceId: deviceId,
      proPlan: plan,
      isPro: isPro,
      hasUsedTrial: stickyTrialUsed,
      trialStartedAt: startedAt,
      trialExpiresAt: trialExpiresAt,
      proExpiresAt: proExpiresAt,
      isRevoked: dbRevoked == '1' || dbRevoked == 'true',
      isClockTampered: clock.isTampered,
      clockWarning: clock.message,
      licenseCode: code,
    );
  }

  Future<void> persistTrial({
    required String startedAt,
    required String expiresAt,
  }) async {
    await _licenseService.saveTrialState(
      startedAt: startedAt,
      expiresAt: expiresAt,
    );
    await _businessRepo.setSetting('has_used_trial', '1');
    await _businessRepo.setSetting('trial_started_at', startedAt);
    await _businessRepo.setSetting('trial_expires_at', expiresAt);
  }

  Future<void> persistActiveLicense({
    required String plan,
    String? licenseCode,
    DateTime? expiresAt,
  }) async {
    await _businessRepo.setSetting('is_pro', '1');
    await _businessRepo.setSetting('pro_plan', plan);
    await _businessRepo.setSetting('is_revoked', '0');
    if (expiresAt != null) {
      await _businessRepo.setSetting(
        'pro_expires_at',
        expiresAt.toUtc().toIso8601String(),
      );
    } else if (plan == 'bon_pro_lifetime') {
      await _businessRepo.setSetting('pro_expires_at', '');
    }
    if (licenseCode != null && licenseCode.isNotEmpty) {
      await _licenseService.saveLicenseCode(licenseCode);
      await _businessRepo.setSetting('license_code', licenseCode);
    }
  }

  Future<({RemoteLicenseSyncResult? remote, bool changed})> syncWithServer({
    required LicenseStatusSnapshot current,
    required String businessName,
    String ownerName = '',
    String waNumber = '',
  }) async {
    final active = current.deviceId.isEmpty ? await loadSnapshot() : current;
    final remote = await _syncService.syncCustomer(
      deviceId: active.deviceId,
      namaUsaha: businessName,
      namaPemilik: ownerName,
      noWa: waNumber,
      tier: active.isPro
          ? active.proPlan
          : (active.isTrialActive ? 'trial' : 'free'),
      expiryDate: active.proExpiresAt ?? active.trialExpiresAt,
    );
    if (remote == null) return (remote: null, changed: false);

    var changed = false;
    if (remote.isRevoked) {
      await _businessRepo.setSetting('is_revoked', '1');
      await _businessRepo.setSetting('is_pro', '0');
      changed = true;
    } else if (active.isRevoked) {
      await _businessRepo.setSetting('is_revoked', '0');
      changed = true;
    }

    if (remote.hasUsedTrial && !active.hasUsedTrial) {
      await _licenseService.markTrialUsedSticky();
      await _businessRepo.setSetting('has_used_trial', '1');
      changed = true;
    }

    final remoteCode = remote.activeLicenseCode?.trim() ?? '';
    if (!remote.isRevoked && remoteCode.isNotEmpty) {
      final verified = await LicenseService.verifyLicenseCode(
        rawCode: remoteCode,
        currentDeviceId: active.deviceId,
      );
      if (verified.isValid) {
        await persistActiveLicense(
          plan: verified.plan ?? 'bon_pro_yearly',
          licenseCode: remoteCode.toUpperCase(),
          expiresAt: verified.expiresAt,
        );
        changed = true;
      }
    }
    return (remote: remote, changed: changed);
  }
}
