import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

class DriveBackupMetadata {
  const DriveBackupMetadata({
    required this.fileId,
    required this.name,
    this.modifiedTime,
    this.sizeBytes,
  });

  final String fileId;
  final String name;
  final String? modifiedTime;
  final int? sizeBytes;
}

class GoogleDriveBackupService {
  GoogleDriveBackupService({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static const String _backupFileName = 'bon_umkm_latest.bonbak';
  static const List<String> _driveScopes = <String>[
    'https://www.googleapis.com/auth/drive.appdata',
  ];

  final http.Client _http;
  bool _initialized = false;
  GoogleSignInAccount? _account;

  GoogleSignInAccount? get currentAccount => _account;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize();
    _initialized = true;
  }

  Future<GoogleSignInAccount?> tryRestoreSession() async {
    try {
      await _ensureInitialized();
      final pending = GoogleSignIn.instance.attemptLightweightAuthentication();
      if (pending == null) return _account;
      _account = await pending;
      return _account;
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount> signIn() async {
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      _account = account;
      var auth = await account.authorizationClient.authorizationForScopes(
        _driveScopes,
      );
      auth ??= await account.authorizationClient.authorizeScopes(_driveScopes);
      if (auth.accessToken.isEmpty) {
        throw StateError('Akses Google Drive appDataFolder tidak diberikan.');
      }
      return account;
    } on GoogleSignInException catch (e) {
      throw StateError(
        'Login Google dibatalkan atau gagal (${e.code.name}).',
      );
    }
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await GoogleSignIn.instance.signOut();
    _account = null;
  }

  Future<Map<String, String>> _authHeaders() async {
    final account = _account ?? await tryRestoreSession();
    if (account == null) {
      throw StateError('Silakan login ke akun Google terlebih dahulu.');
    }
    var headers = await account.authorizationClient.authorizationHeaders(
      _driveScopes,
    );
    if (headers == null) {
      await account.authorizationClient.authorizeScopes(_driveScopes);
      headers = await account.authorizationClient.authorizationHeaders(
        _driveScopes,
      );
    }
    if (headers == null) {
      throw StateError('Izin akses folder aplikasi Google Drive ditolak.');
    }
    return headers;
  }

  Future<DriveBackupMetadata?> getLatestBackupMetadata() async {
    try {
      final headers = await _authHeaders();
      final uri = Uri.https('www.googleapis.com', '/drive/v3/files', <String, String>{
        'spaces': 'appDataFolder',
        'q': 'name=\'$_backupFileName\' and trashed=false',
        'fields': 'files(id,name,modifiedTime,size)',
        'orderBy': 'modifiedTime desc',
      });
      final res = await _http.get(uri, headers: headers);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw StateError(
          'Gagal memeriksa backup Google Drive (HTTP ${res.statusCode}).',
        );
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final files = (body['files'] as List<dynamic>?) ?? const <dynamic>[];
      if (files.isEmpty) return null;
      final first = files.first as Map<String, dynamic>;
      return DriveBackupMetadata(
        fileId: first['id'] as String,
        name: (first['name'] as String?) ?? _backupFileName,
        modifiedTime: first['modifiedTime'] as String?,
        sizeBytes: int.tryParse((first['size'] ?? '').toString()),
      );
    } on SocketException {
      throw StateError('Tidak ada koneksi internet untuk mengakses Google Drive.');
    }
  }

  Future<DriveBackupMetadata> uploadBackup(Uint8List bytes) async {
    try {
      final headers = await _authHeaders();
      final existing = await getLatestBackupMetadata();
      if (existing != null) {
        final patchUri = Uri.parse(
          'https://www.googleapis.com/upload/drive/v3/files/${existing.fileId}?uploadType=media&fields=id,name,modifiedTime,size',
        );
        final res = await _http.patch(
          patchUri,
          headers: <String, String>{
            ...headers,
            'Content-Type': 'application/octet-stream',
          },
          body: bytes,
        );
        return _parseUploadResponse(res);
      }

      const boundary = 'bon_drive_boundary_v1';
      final metadataJson = jsonEncode(<String, dynamic>{
        'name': _backupFileName,
        'parents': <String>['appDataFolder'],
      });
      final partHead = utf8.encode(
        '--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
        '$metadataJson\r\n--$boundary\r\n'
        'Content-Type: application/octet-stream\r\n\r\n',
      );
      final partTail = utf8.encode('\r\n--$boundary--');
      final multipartBody = Uint8List.fromList(<int>[
        ...partHead,
        ...bytes,
        ...partTail,
      ]);

      final postUri = Uri.parse(
        'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart&fields=id,name,modifiedTime,size',
      );
      final res = await _http.post(
        postUri,
        headers: <String, String>{
          ...headers,
          'Content-Type': 'multipart/related; boundary=$boundary',
        },
        body: multipartBody,
      );
      return _parseUploadResponse(res);
    } on SocketException {
      throw StateError('Tidak ada koneksi internet. Periksa Wi-Fi/kuota Anda.');
    }
  }

  DriveBackupMetadata _parseUploadResponse(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw StateError(
        'Unggah backup ke Google Drive gagal (HTTP ${res.statusCode}).',
      );
    }
    final map = jsonDecode(res.body) as Map<String, dynamic>;
    return DriveBackupMetadata(
      fileId: map['id'] as String,
      name: (map['name'] as String?) ?? _backupFileName,
      modifiedTime: map['modifiedTime'] as String?,
      sizeBytes: int.tryParse((map['size'] ?? '').toString()),
    );
  }

  Future<Uint8List> downloadLatestBackup() async {
    try {
      final meta = await getLatestBackupMetadata();
      if (meta == null) {
        throw StateError('Belum ada file backup tersimpan di Google Drive.');
      }
      final headers = await _authHeaders();
      final uri = Uri.parse(
        'https://www.googleapis.com/drive/v3/files/${meta.fileId}?alt=media',
      );
      final res = await _http.get(uri, headers: headers);
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw StateError(
          'Gagal mengunduh backup dari Google Drive (HTTP ${res.statusCode}).',
        );
      }
      return res.bodyBytes;
    } on SocketException {
      throw StateError('Tidak ada koneksi internet untuk mengunduh backup.');
    }
  }
}
