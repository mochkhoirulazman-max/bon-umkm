import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../core/constants/build_flags.dart';

class LicenseVerificationResult {
  const LicenseVerificationResult({
    required this.isValid,
    this.plan,
    this.deviceId,
    this.expiresAt,
    this.errorMessage = '',
  });

  final bool isValid;
  final String? plan;
  final String? deviceId;
  final DateTime? expiresAt;
  final String errorMessage;
}

class ClockCheckResult {
  const ClockCheckResult({
    required this.isTampered,
    required this.verifiedNow,
    this.message = '',
  });

  final bool isTampered;
  final DateTime verifiedNow;
  final String message;
}

class LicenseService {
  LicenseService({
    FlutterSecureStorage? secureStorage,
    MethodChannel? deviceChannel,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _deviceChannel = deviceChannel ?? _defaultDeviceChannel;

  static const String defaultPublicKeyBase64 = kBonEd25519PubKey;
  static const String appId = 'bon-umkm';
  static const String _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  static const MethodChannel _defaultDeviceChannel = MethodChannel(
    'com.digitalapps.bonumkm/device_identity',
  );

  static const String _deviceIdKey = 'bon_device_id_v1';
  static const String _lastKnownTsKey = 'bon_last_known_ts_v1';
  static const String _trialUsedKey = 'bon_trial_used_v1';
  static const String _trialStartedKey = 'bon_trial_started_v1';
  static const String _trialExpiresKey = 'bon_trial_expires_v1';
  static const String _licenseCodeKey = 'bon_license_code_v1';

  final FlutterSecureStorage _secureStorage;
  final MethodChannel _deviceChannel;

  static String encodeBase32NoPad(Uint8List bytes) {
    if (bytes.isEmpty) return '';
    final out = StringBuffer();
    var buffer = 0;
    var bitsLeft = 0;
    for (final b in bytes) {
      buffer = (buffer << 8) | (b & 0xFF);
      bitsLeft += 8;
      while (bitsLeft >= 5) {
        final index = (buffer >> (bitsLeft - 5)) & 0x1F;
        bitsLeft -= 5;
        out.write(_base32Alphabet[index]);
      }
    }
    if (bitsLeft > 0) {
      final index = (buffer << (5 - bitsLeft)) & 0x1F;
      out.write(_base32Alphabet[index]);
    }
    return out.toString();
  }

  static Uint8List decodeBase32NoPad(String input) {
    final clean = input.trim().toUpperCase().replaceAll('=', '');
    if (clean.isEmpty) return Uint8List(0);
    final bytes = <int>[];
    var buffer = 0;
    var bitsLeft = 0;
    for (var i = 0; i < clean.length; i++) {
      final idx = _base32Alphabet.indexOf(clean[i]);
      if (idx < 0) {
        throw const FormatException('Karakter Base32 tidak valid.');
      }
      buffer = (buffer << 5) | idx;
      bitsLeft += 5;
      if (bitsLeft >= 8) {
        bytes.add((buffer >> (bitsLeft - 8)) & 0xFF);
        bitsLeft -= 8;
      }
    }
    return Uint8List.fromList(bytes);
  }

  static String formatHardwareHashToDeviceId(String rawHash) {
    final digest = sha256.convert(utf8.encode(rawHash.trim())).bytes;
    final b32 = encodeBase32NoPad(Uint8List.fromList(digest));
    return 'BON-${b32.substring(0, 8)}';
  }

  static bool isClockTampered({
    required DateTime deviceNow,
    required DateTime lastKnownTimestamp,
    Duration tolerance = const Duration(minutes: 15),
  }) {
    return lastKnownTimestamp.toUtc().difference(deviceNow.toUtc()) > tolerance;
  }

  static Future<LicenseVerificationResult> verifyLicenseCode({
    required String rawCode,
    required String currentDeviceId,
    String? publicKeyBase64,
    DateTime? nowOverride,
  }) async {
    final normalized = rawCode.trim().toUpperCase();
    final parts = normalized.split('-');
    if (parts.length != 3 || parts[0] != 'BONPRO') {
      return const LicenseVerificationResult(
        isValid: false,
        errorMessage: 'Format kode wajib BONPRO-<PAYLOAD>-<SIG>.',
      );
    }

    try {
      final pubKeyBytes = base64Decode(
        (publicKeyBase64 ?? defaultPublicKeyBase64).trim(),
      );
      if (pubKeyBytes.length != 32) {
        return const LicenseVerificationResult(
          isValid: false,
          errorMessage: 'Konfigurasi kunci publik Ed25519 tidak valid.',
        );
      }

      final payloadBytes = decodeBase32NoPad(parts[1]);
      final sigBytes = decodeBase32NoPad(parts[2]);
      if (payloadBytes.isEmpty || sigBytes.length != 64) {
        return const LicenseVerificationResult(
          isValid: false,
          errorMessage: 'Panjang payload atau tanda tangan kode tidak valid.',
        );
      }

      final algorithm = Ed25519();
      final verified = await algorithm.verify(
        payloadBytes,
        signature: Signature(
          sigBytes,
          publicKey: SimplePublicKey(pubKeyBytes, type: KeyPairType.ed25519),
        ),
      );
      if (!verified) {
        return const LicenseVerificationResult(
          isValid: false,
          errorMessage: 'Tanda tangan digital Ed25519 tidak valid.',
        );
      }

      final decoded = jsonDecode(utf8.decode(payloadBytes));
      if (decoded is! Map<String, dynamic>) {
        return const LicenseVerificationResult(
          isValid: false,
          errorMessage: 'Payload kode lisensi rusak.',
        );
      }

      final payloadApp = (decoded['app_id'] ?? decoded['appId'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (payloadApp.isNotEmpty && payloadApp != appId) {
        return const LicenseVerificationResult(
          isValid: false,
          errorMessage: 'Kode lisensi ini bukan untuk aplikasi BON.',
        );
      }

      final payloadDid = (decoded['device_id'] ??
              decoded['deviceId'] ??
              decoded['did'] ??
              '')
          .toString()
          .trim()
          .toUpperCase();
      if (payloadDid.isNotEmpty &&
          payloadDid != '*' &&
          payloadDid != currentDeviceId.trim().toUpperCase()) {
        return LicenseVerificationResult(
          isValid: false,
          errorMessage:
              'Kode lisensi terdaftar untuk perangkat lain ($payloadDid).',
        );
      }

      final rawPlan =
          (decoded['plan'] ?? decoded['tier'] ?? 'bon_pro_yearly').toString();
      final plan = _normalizePlan(rawPlan);
      final expiresAt = _parseExpiry(
        decoded['expires_at'] ?? decoded['expiresAt'] ?? decoded['exp'],
      );
      final now = (nowOverride ?? DateTime.now()).toUtc();
      if (plan != 'bon_pro_lifetime' &&
          expiresAt != null &&
          expiresAt.isBefore(now)) {
        return LicenseVerificationResult(
          isValid: false,
          plan: plan,
          expiresAt: expiresAt,
          errorMessage: 'Masa aktif kode lisensi ini telah berakhir.',
        );
      }

      return LicenseVerificationResult(
        isValid: true,
        plan: plan,
        deviceId: currentDeviceId.toUpperCase(),
        expiresAt: expiresAt,
      );
    } on FormatException {
      return const LicenseVerificationResult(
        isValid: false,
        errorMessage: 'Kode aktivasi mengandung karakter tidak valid.',
      );
    } catch (_) {
      return const LicenseVerificationResult(
        isValid: false,
        errorMessage: 'Gagal memverifikasi kode lisensi.',
      );
    }
  }

  static String _normalizePlan(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.contains('lifetime')) return 'bon_pro_lifetime';
    if (lower.contains('month')) return 'bon_pro_monthly';
    return 'bon_pro_yearly';
  }

  static DateTime? _parseExpiry(Object? raw) {
    if (raw == null) return null;
    if (raw is int) {
      final ms = raw < 100000000000 ? raw * 1000 : raw;
      return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    }
    final text = raw.toString().trim();
    if (text.isEmpty || text.toLowerCase() == 'lifetime') return null;
    final numeric = int.tryParse(text);
    if (numeric != null) {
      final ms = numeric < 100000000000 ? numeric * 1000 : numeric;
      return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    }
    return DateTime.tryParse(text)?.toUtc();
  }

  Future<String> getOrCreateDeviceId() async {
    try {
      final hw = await _deviceChannel.invokeMethod<String>('getStableHardwareId');
      if (hw != null && hw.trim().isNotEmpty) {
        final formatted = formatHardwareHashToDeviceId(hw);
        await _safeWrite(_deviceIdKey, formatted);
        return formatted;
      }
    } catch (_) {
      // Lanjut baca/buat cadangan terenkripsi jika channel belum tersedia.
    }

    final existing = await _safeRead(_deviceIdKey);
    if (existing != null && existing.startsWith('BON-') && existing.length == 12) {
      return existing;
    }
    final rng = Random.secure();
    final bytes = Uint8List.fromList(
      List<int>.generate(16, (_) => rng.nextInt(256)),
    );
    final generated = 'BON-${encodeBase32NoPad(bytes).substring(0, 8)}';
    await _safeWrite(_deviceIdKey, generated);
    return generated;
  }

  Future<ClockCheckResult> checkAndUpdateClock({DateTime? nowOverride}) async {
    final now = (nowOverride ?? DateTime.now()).toUtc();
    final rawLast = await _safeRead(_lastKnownTsKey);
    final lastMs = int.tryParse(rawLast ?? '');
    if (lastMs != null) {
      final lastDt = DateTime.fromMillisecondsSinceEpoch(lastMs, isUtc: true);
      if (isClockTampered(deviceNow: now, lastKnownTimestamp: lastDt)) {
        return ClockCheckResult(
          isTampered: true,
          verifiedNow: now,
          message:
              'Aktifkan Tanggal & Waktu Otomatis perangkat agar Trial/PRO tetap valid.',
        );
      }
    }
    if (lastMs == null || now.millisecondsSinceEpoch > lastMs) {
      await _safeWrite(_lastKnownTsKey, now.millisecondsSinceEpoch.toString());
    }
    return ClockCheckResult(isTampered: false, verifiedNow: now);
  }

  Future<DateTime?> fetchOnlineHttpDate({http.Client? client}) async {
    final httpClient = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final res = await httpClient
          .head(Uri.parse('https://www.google.com/generate_204'))
          .timeout(const Duration(seconds: 4));
      final dateHeader = res.headers['date'];
      if (dateHeader == null || dateHeader.isEmpty) return null;
      final parsed = HttpDate.parse(dateHeader).toUtc();
      final rawLast = await _safeRead(_lastKnownTsKey);
      final lastMs = int.tryParse(rawLast ?? '');
      if (lastMs == null || parsed.millisecondsSinceEpoch > lastMs) {
        await _safeWrite(_lastKnownTsKey, parsed.millisecondsSinceEpoch.toString());
      }
      return parsed;
    } catch (_) {
      return null;
    } finally {
      if (shouldClose) {
        httpClient.close();
      }
    }
  }

  Future<({bool hasUsedTrial, String? startedAt, String? expiresAt, String? licenseCode})>
      readSecureEntitlements() async {
    final used = await _safeRead(_trialUsedKey);
    final started = await _safeRead(_trialStartedKey);
    final expires = await _safeRead(_trialExpiresKey);
    final code = await _safeRead(_licenseCodeKey);
    return (
      hasUsedTrial: used == '1',
      startedAt: started,
      expiresAt: expires,
      licenseCode: code,
    );
  }

  Future<void> saveTrialState({
    required String startedAt,
    required String expiresAt,
  }) async {
    await _safeWrite(_trialUsedKey, '1');
    await _safeWrite(_trialStartedKey, startedAt);
    await _safeWrite(_trialExpiresKey, expiresAt);
  }

  Future<void> markTrialUsedSticky() async {
    await _safeWrite(_trialUsedKey, '1');
  }

  Future<void> saveLicenseCode(String code) async {
    await _safeWrite(_licenseCodeKey, code.trim().toUpperCase());
  }

  Future<String?> _safeRead(String key) async {
    try {
      return await _secureStorage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeWrite(String key, String value) async {
    try {
      await _secureStorage.write(key: key, value: value);
    } catch (_) {
      // Aman saat berjalan di lingkungan unit test tanpa secure keystore.
    }
  }
}
