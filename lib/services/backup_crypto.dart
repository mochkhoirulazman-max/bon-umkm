import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash_crypto;
import 'package:cryptography/cryptography.dart';

const String _magicHeader = 'BONBAK1\n';
const int defaultPbkdf2Iterations = 100000;

Uint8List _randomBytes(int length) {
  final rng = Random.secure();
  final out = Uint8List(length);
  for (var i = 0; i < length; i++) {
    out[i] = rng.nextInt(256);
  }
  return out;
}

/// Top-level isolate entrypoint for encrypting `.bonbak` backups via `compute()`.
Future<Uint8List> encryptBonbakInIsolate(Map<String, dynamic> params) async {
  final jsonString = params['jsonString'] as String;
  final password = params['password'] as String;
  final iterations = (params['iterations'] as int?) ?? defaultPbkdf2Iterations;
  if (password.isEmpty) {
    throw ArgumentError('Kata sandi backup tidak boleh kosong.');
  }

  final plainBytes = utf8.encode(jsonString);
  final plainSha256 = hash_crypto.sha256.convert(plainBytes).toString();
  final salt = _randomBytes(16);

  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  );
  final secretKey = await pbkdf2.deriveKeyFromPassword(
    password: password,
    nonce: salt,
  );

  final aesGcm = AesGcm.with256bits();
  final nonce = aesGcm.newNonce();
  final box = await aesGcm.encrypt(
    plainBytes,
    secretKey: secretKey,
    nonce: nonce,
  );

  final envelope = <String, dynamic>{
    'v': 1,
    'alg': 'PBKDF2-SHA256+AES-256-GCM',
    'iter': iterations,
    'salt': base64Encode(salt),
    'nonce': base64Encode(box.nonce),
    'mac': base64Encode(box.mac.bytes),
    'ct': base64Encode(box.cipherText),
    'sha256': plainSha256,
  };

  final headerBytes = utf8.encode(_magicHeader);
  final bodyBytes = utf8.encode(jsonEncode(envelope));
  return Uint8List.fromList(<int>[...headerBytes, ...bodyBytes]);
}

/// Top-level isolate entrypoint for decrypting & authenticating `.bonbak` backups.
Future<String> decryptBonbakInIsolate(Map<String, dynamic> params) async {
  final bytes = params['bytes'] as Uint8List;
  final password = params['password'] as String;
  if (password.isEmpty) {
    throw const FormatException('Masukkan kata sandi untuk membuka backup.');
  }

  final headerBytes = utf8.encode(_magicHeader);
  if (bytes.length <= headerBytes.length) {
    throw const FormatException('File .bonbak rusak atau bukan format BON.');
  }
  for (var i = 0; i < headerBytes.length; i++) {
    if (bytes[i] != headerBytes[i]) {
      throw const FormatException('Header file .bonbak tidak dikenali.');
    }
  }

  final Map<String, dynamic> envelope;
  try {
    final jsonPart = utf8.decode(bytes.sublist(headerBytes.length));
    final decoded = jsonDecode(jsonPart);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Metadata enkripsi .bonbak tidak valid.');
    }
    envelope = decoded;
  } catch (e) {
    if (e is FormatException) rethrow;
    throw const FormatException('Format metadata .bonbak rusak.');
  }

  final iterations = envelope['iter'];
  final saltB64 = envelope['salt'];
  final nonceB64 = envelope['nonce'];
  final macB64 = envelope['mac'];
  final ctB64 = envelope['ct'];
  final expectedSha = envelope['sha256'];

  if (iterations is! int ||
      iterations < 1000 ||
      saltB64 is! String ||
      nonceB64 is! String ||
      macB64 is! String ||
      ctB64 is! String ||
      expectedSha is! String) {
    throw const FormatException('Data terenkripsi .bonbak tidak lengkap.');
  }

  try {
    final salt = base64Decode(saltB64);
    final nonce = base64Decode(nonceB64);
    final macBytes = base64Decode(macB64);
    final cipherText = base64Decode(ctB64);

    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final secretKey = await pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );

    final aesGcm = AesGcm.with256bits();
    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );
    final plainBytes = await aesGcm.decrypt(
      secretBox,
      secretKey: secretKey,
    );

    final actualSha = hash_crypto.sha256.convert(plainBytes).toString();
    if (actualSha != expectedSha) {
      throw const FormatException('Checksum isi backup tidak cocok.');
    }
    return utf8.decode(plainBytes);
  } on SecretBoxAuthenticationError {
    throw const FormatException(
      'Kata sandi salah atau file backup telah dimodifikasi.',
    );
  } catch (e) {
    if (e is FormatException) rethrow;
    throw const FormatException(
      'Gagal mendekripsi backup. Periksa kata sandi atau keutuhan file.',
    );
  }
}
