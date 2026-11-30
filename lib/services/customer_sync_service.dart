import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../core/constants/build_flags.dart';

class RemoteLicenseSyncResult {
  const RemoteLicenseSyncResult({
    this.isRevoked = false,
    this.hasUsedTrial = false,
    this.activeLicenseCode,
    this.tier,
    this.expiryDate,
  });

  final bool isRevoked;
  final bool hasUsedTrial;
  final String? activeLicenseCode;
  final String? tier;
  final String? expiryDate;
}

class CustomerSyncService {
  CustomerSyncService({
    String? supabaseUrl,
    String? supabaseAnonKey,
    http.Client? httpClient,
  }) : _supabaseUrl = (supabaseUrl ?? kSupabaseUrl).trim(),
       _supabaseAnonKey = (supabaseAnonKey ?? kSupabaseAnonKey).trim(),
       _http = httpClient;

  static const String appId = 'bon-umkm';

  final String _supabaseUrl;
  final String _supabaseAnonKey;
  final http.Client? _http;

  bool get isConfigured =>
      _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;

  static Map<String, dynamic> buildTelemetryPayload({
    required bool isPlayStoreBuild,
    required String deviceId,
    required String namaUsaha,
    String namaPemilik = '',
    String noWa = '',
    required String tier,
    String? expiryDate,
    String appVersion = AppConstants.appVersion,
  }) {
    return <String, dynamic>{
      'app_id': appId,
      'device_id': deviceId,
      'nama_usaha': namaUsaha.trim(),
      // Strict Play Store Data Safety: 0 Personal Identifiers when PLAY_STORE_BUILD=true.
      'nama_pemilik': isPlayStoreBuild ? '' : namaPemilik.trim(),
      'no_wa': isPlayStoreBuild ? '' : noWa.trim(),
      'tier': tier,
      'expiry_date': expiryDate,
      'app_version': appVersion,
      'is_play_store_build': isPlayStoreBuild,
    };
  }

  Future<RemoteLicenseSyncResult?> syncCustomer({
    required String deviceId,
    required String namaUsaha,
    String namaPemilik = '',
    String noWa = '',
    required String tier,
    String? expiryDate,
  }) async {
    if (!isConfigured || deviceId.isEmpty) return null;

    final client = _http ?? http.Client();
    final shouldClose = _http == null;
    try {
      final base = _supabaseUrl.endsWith('/')
          ? _supabaseUrl.substring(0, _supabaseUrl.length - 1)
          : _supabaseUrl;
      final uri = Uri.parse(
        '$base/rest/v1/customers?on_conflict=device_id,app_id',
      );
      final payload = buildTelemetryPayload(
        isPlayStoreBuild: kIsPlayStoreBuild,
        deviceId: deviceId,
        namaUsaha: namaUsaha,
        namaPemilik: namaPemilik,
        noWa: noWa,
        tier: tier,
        expiryDate: expiryDate,
      );

      final res = await client
          .post(
            uri,
            headers: <String, String>{
              'apikey': _supabaseAnonKey,
              'Authorization': 'Bearer $_supabaseAnonKey',
              'Content-Type': 'application/json',
              'Prefer': 'resolution=merge-duplicates,return=representation',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode < 200 || res.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(res.body);
      final Map<String, dynamic>? row;
      if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
        row = Map<String, dynamic>.from(decoded.first as Map);
      } else if (decoded is Map) {
        row = Map<String, dynamic>.from(decoded);
      } else {
        row = null;
      }
      if (row == null) return null;

      return RemoteLicenseSyncResult(
        isRevoked: row['is_revoked'] == true,
        hasUsedTrial: row['has_used_trial'] == true,
        activeLicenseCode: row['active_license_code']?.toString(),
        tier: row['tier']?.toString(),
        expiryDate: row['expiry_date']?.toString(),
      );
    } catch (_) {
      return null;
    } finally {
      if (shouldClose) {
        client.close();
      }
    }
  }
}
