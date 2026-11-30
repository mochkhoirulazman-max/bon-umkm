import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/repositories/backup_repo.dart';
import 'backup_crypto.dart';

class BackupService {
  BackupService(this._backupRepo);

  final BackupRepository _backupRepo;

  Future<Uint8List> createEncryptedBackupBytes(
    String password, {
    int iterations = defaultPbkdf2Iterations,
  }) async {
    final snapshot = await _backupRepo.exportDatabaseSnapshot();
    final jsonString = jsonEncode(snapshot);
    return compute(encryptBonbakInIsolate, <String, dynamic>{
      'jsonString': jsonString,
      'password': password,
      'iterations': iterations,
    });
  }

  Future<void> restoreFromEncryptedBytes(
    Uint8List bytes,
    String password, {
    String operatorNama = 'Pemilik',
  }) async {
    final jsonString = await compute(decryptBonbakInIsolate, <String, dynamic>{
      'bytes': bytes,
      'password': password,
    });
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Isi backup JSON tidak valid.');
    }
    await _backupRepo.restoreDatabaseSnapshot(
      decoded,
      operatorNama: operatorNama,
    );
  }

  static String defaultBackupFileName() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    return 'bon_backup_$y$m${d}_$hh$mm.bonbak';
  }

  Future<String?> saveBytesWithSaf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    return FilePicker.platform.saveFile(
      dialogTitle: 'Simpan Backup BON (.bonbak)',
      fileName: fileName,
      bytes: bytes,
    );
  }

  Future<void> shareBackupBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles(
      <XFile>[XFile(file.path)],
      subject: 'Backup Terenkripsi BON UMKM',
      text: 'Simpan file .bonbak ini di tempat aman bersama kata sandinya.',
    );
  }

  Future<({String name, Uint8List bytes})?> pickLocalBackupFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.first;
    var bytes = picked.bytes;
    if (bytes == null && picked.path != null) {
      bytes = await File(picked.path!).readAsBytes();
    }
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('File backup kosong atau tidak dapat dibaca.');
    }
    return (name: picked.name, bytes: bytes);
  }
}
