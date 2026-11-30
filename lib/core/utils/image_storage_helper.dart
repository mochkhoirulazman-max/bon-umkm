import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ImageStorageHelper {
  ImageStorageHelper._();

  static const Uuid _uuid = Uuid();

  /// Copies a picked receipt image into permanent app documents directory.
  static Future<String> saveReceiptPhoto(String sourcePath) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(docsDir.path, 'receipt_photos'));
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final ext = p.extension(sourcePath).isEmpty
        ? '.jpg'
        : p.extension(sourcePath);
    final targetPath = p.join(folder.path, '${_uuid.v4()}$ext');
    final copied = await File(sourcePath).copy(targetPath);
    return copied.path;
  }
}
