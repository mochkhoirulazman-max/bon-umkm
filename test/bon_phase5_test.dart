import 'dart:convert';
import 'dart:typed_data';

import 'package:bon_umkm/core/utils/pro_gate_helper.dart';
import 'package:bon_umkm/features/settings/legal_document_sheet.dart';
import 'package:bon_umkm/services/customer_sync_service.dart';
import 'package:bon_umkm/services/license_service.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> _signLicenseToken({
  required SimpleKeyPair keyPair,
  required Map<String, dynamic> payload,
}) async {
  final payloadBytes = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
  final sig = await Ed25519().sign(payloadBytes, keyPair: keyPair);
  final payloadB32 = LicenseService.encodeBase32NoPad(payloadBytes);
  final sigB32 = LicenseService.encodeBase32NoPad(Uint8List.fromList(sig.bytes));
  return 'BONPRO-$payloadB32-$sigB32';
}

void main() {
  group('Phase 5: Ed25519 Licensing, Play Store Safety & Strict PRO Gating', () {
    test('defaultPublicKeyBase64 decodes to 32-byte Ed25519 key & verifies BONPRO tokens', () async {
      final defaultPubBytes = base64Decode(LicenseService.defaultPublicKeyBase64);
      expect(defaultPubBytes.length, 32);

      // Generate deterministic test Ed25519 keypair (zero production private key in repo).
      final seed = List<int>.generate(32, (i) => (i * 7 + 13) & 0xFF);
      final keyPair = await Ed25519().newKeyPairFromSeed(seed);
      final pubKey = await keyPair.extractPublicKey();
      final pubKeyB64 = base64Encode(pubKey.bytes);

      const deviceId = 'BON-ABCD1234';
      final validFuture = DateTime.now().toUtc().add(const Duration(days: 90));
      final validToken = await _signLicenseToken(
        keyPair: keyPair,
        payload: <String, dynamic>{
          'app_id': 'bon-umkm',
          'device_id': deviceId,
          'plan': 'bon_pro_yearly',
          'expires_at': validFuture.toIso8601String(),
        },
      );

      final okRes = await LicenseService.verifyLicenseCode(
        rawCode: validToken,
        currentDeviceId: deviceId,
        publicKeyBase64: pubKeyB64,
      );
      expect(okRes.isValid, isTrue);
      expect(okRes.plan, 'bon_pro_yearly');
      expect(okRes.deviceId, deviceId);

      // Wrong device ID is rejected.
      final wrongDev = await LicenseService.verifyLicenseCode(
        rawCode: validToken,
        currentDeviceId: 'BON-ZZZZ9999',
        publicKeyBase64: pubKeyB64,
      );
      expect(wrongDev.isValid, isFalse);

      // Expired token is rejected.
      final expiredToken = await _signLicenseToken(
        keyPair: keyPair,
        payload: <String, dynamic>{
          'app_id': 'bon-umkm',
          'device_id': deviceId,
          'plan': 'bon_pro_monthly',
          'expires_at': DateTime.utc(2020, 1, 1).toIso8601String(),
        },
      );
      final expRes = await LicenseService.verifyLicenseCode(
        rawCode: expiredToken,
        currentDeviceId: deviceId,
        publicKeyBase64: pubKeyB64,
      );
      expect(expRes.isValid, isFalse);

      // Tampering 1 character in signature is rejected.
      final segments = validToken.split('-');
      final lastChar = segments[2][0] == 'A' ? 'B' : 'A';
      final tampered = '${segments[0]}-${segments[1]}-$lastChar${segments[2].substring(1)}';
      final tamperRes = await LicenseService.verifyLicenseCode(
        rawCode: tampered,
        currentDeviceId: deviceId,
        publicKeyBase64: pubKeyB64,
      );
      expect(tamperRes.isValid, isFalse);
    });

    test('Anti-clock-tampering flags rollback > 15 minutes cleanly', () {
      final lastKnown = DateTime.utc(2026, 6, 15, 12, 0);
      expect(
        LicenseService.isClockTampered(
          deviceNow: DateTime.utc(2026, 6, 15, 11, 40),
          lastKnownTimestamp: lastKnown,
        ),
        isTrue,
      );
      expect(
        LicenseService.isClockTampered(
          deviceNow: DateTime.utc(2026, 6, 15, 11, 55),
          lastKnownTimestamp: lastKnown,
        ),
        isFalse,
      );
      expect(
        LicenseService.isClockTampered(
          deviceNow: DateTime.utc(2026, 6, 15, 13, 0),
          lastKnownTimestamp: lastKnown,
        ),
        isFalse,
      );
    });

    test('Play Store build enforces 0 PII telemetry and 0 Direct payment leaks in terms', () {
      final playPayload = CustomerSyncService.buildTelemetryPayload(
        isPlayStoreBuild: true,
        deviceId: 'BON-TEST0001',
        namaUsaha: 'Warung Maju',
        namaPemilik: 'Budi Rahasia',
        noWa: '081234567890',
        tier: 'bon_pro_yearly',
      );
      expect(playPayload['app_id'], 'bon-umkm');
      expect(playPayload['nama_pemilik'], '');
      expect(playPayload['no_wa'], '');

      final directPayload = CustomerSyncService.buildTelemetryPayload(
        isPlayStoreBuild: false,
        deviceId: 'BON-TEST0001',
        namaUsaha: 'Warung Maju',
        namaPemilik: 'Budi',
        noWa: '081234567890',
        tier: 'bon_pro_yearly',
      );
      expect(directPayload['nama_pemilik'], 'Budi');
      expect(directPayload['no_wa'], '081234567890');

      final playTerms = LegalDocumentSheet.buildTermsSections(
        isPlayStoreBuild: true,
      )
          .map((s) => '${s.title} ${s.body}'.toLowerCase())
          .join(' ');
      expect(playTerms.contains('dana'), isFalse);
      expect(playTerms.contains('082130678956'), isFalse);
      expect(playTerms.contains('qris'), isFalse);
      expect(playTerms.contains('direct apk'), isFalse);
    });

    test('ProGateHelper enforces strict Free limits vs unlimited PRO access', () {
      expect(ProGateHelper.canAddBusiness(hasProAccess: false, currentCount: 0), isTrue);
      expect(ProGateHelper.canAddBusiness(hasProAccess: false, currentCount: 1), isFalse);
      expect(ProGateHelper.canAddBusiness(hasProAccess: true, currentCount: 5), isTrue);

      expect(ProGateHelper.canAddWallet(hasProAccess: false, currentCount: 0), isTrue);
      expect(ProGateHelper.canAddWallet(hasProAccess: false, currentCount: 1), isFalse);
      expect(ProGateHelper.canAddWallet(hasProAccess: true, currentCount: 8), isTrue);

      expect(ProGateHelper.canAddContact(hasProAccess: false, currentActiveCount: 14), isTrue);
      expect(ProGateHelper.canAddContact(hasProAccess: false, currentActiveCount: 15), isFalse);
      expect(ProGateHelper.canAddContact(hasProAccess: true, currentActiveCount: 50), isTrue);

      expect(ProGateHelper.canAddProduct(hasProAccess: false, currentActiveCount: 19), isTrue);
      expect(ProGateHelper.canAddProduct(hasProAccess: false, currentActiveCount: 20), isFalse);
      expect(ProGateHelper.canAddProduct(hasProAccess: true, currentActiveCount: 100), isTrue);
    });
  });
}
