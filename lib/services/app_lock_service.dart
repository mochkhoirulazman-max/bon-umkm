import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class AppLockService {
  AppLockService({
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _localAuth = localAuth ?? LocalAuthentication();

  static const String _pinHashKey = 'bon_app_pin_hash_v1';
  static const String _biometricEnabledKey = 'bon_app_biometric_enabled_v1';
  static const String _hashPrefix = 'v1';

  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;

  static Uint8List generateSalt([int length = 16]) {
    final rng = Random.secure();
    final salt = Uint8List(length);
    for (var i = 0; i < length; i++) {
      salt[i] = rng.nextInt(256);
    }
    return salt;
  }

  static bool isValidPinFormat(String pin) {
    return RegExp(r'^\d{4,6}$').hasMatch(pin);
  }

  static String hashPin(String pin, Uint8List salt) {
    if (!isValidPinFormat(pin)) {
      throw ArgumentError('PIN wajib 4 sampai 6 digit angka.');
    }
    if (salt.length < 16) {
      throw ArgumentError('Salt PIN minimal 16 byte.');
    }
    final combined = <int>[...salt, ...utf8.encode(pin)];
    final digestHex = sha256.convert(combined).toString();
    final saltB64 = base64UrlEncode(salt);
    return '$_hashPrefix:$saltB64:$digestHex';
  }

  static bool verifyPinHash(String pin, String storedHash) {
    if (!isValidPinFormat(pin)) return false;
    final parts = storedHash.split(':');
    if (parts.length != 3 || parts[0] != _hashPrefix) return false;
    try {
      final salt = Uint8List.fromList(base64Url.decode(parts[1]));
      final candidate = hashPin(pin, salt);
      final expectedBytes = utf8.encode(storedHash);
      final candidateBytes = utf8.encode(candidate);
      if (expectedBytes.length != candidateBytes.length) return false;
      var diff = 0;
      for (var i = 0; i < expectedBytes.length; i++) {
        diff |= expectedBytes[i] ^ candidateBytes[i];
      }
      return diff == 0;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isPinEnabled() async {
    try {
      final stored = await _secureStorage.read(key: _pinHashKey);
      return stored != null && stored.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> setPin(String pin) async {
    final salt = generateSalt(16);
    final hashed = hashPin(pin, salt);
    await _secureStorage.write(key: _pinHashKey, value: hashed);
  }

  Future<void> disablePin() async {
    await _secureStorage.delete(key: _pinHashKey);
    await _secureStorage.delete(key: _biometricEnabledKey);
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _secureStorage.read(key: _pinHashKey);
    if (stored == null || stored.isEmpty) return false;
    return verifyPinHash(pin, stored);
  }

  Future<bool> isBiometricEnabled() async {
    try {
      final val = await _secureStorage.read(key: _biometricEnabledKey);
      return val == '1';
    } catch (_) {
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _secureStorage.write(
      key: _biometricEnabledKey,
      value: enabled ? '1' : '0',
    );
  }

  Future<bool> canUseBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric({
    String reason = 'Verifikasi identitas untuk membuka BON',
  }) async {
    try {
      final available = await canUseBiometrics();
      if (!available) return false;
      return await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
