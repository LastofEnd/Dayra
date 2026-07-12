import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'repo.dart';

class Backup {
  static Future<String?> exportJson({
    required bool includeHistory,
    required String dialogTitle,
  }) async {
    final data = await Repo.instance.exportBackup(includeHistory: includeHistory);
    final jsonStr = const JsonEncoder.withIndent('  ').convert(data);
    final bytes = Uint8List.fromList(utf8.encode(jsonStr));

    final path = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: 'backup_${DateTime.now().millisecondsSinceEpoch}.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: bytes,
    );

    if (path == null) return null;
    return path;
  }

  static Future<bool> importJson({
    required bool replaceAll,
    required String dialogTitle,
    required String readError,
    required String invalidFormatError,
    required String unsupportedVersionError,
  }) async {
    final res = await FilePicker.platform.pickFiles(
      dialogTitle: dialogTitle,
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );

    if (res == null || res.files.isEmpty) return false;
    final f = res.files.first;

    String content;
    if (f.bytes != null) {
      content = utf8.decode(f.bytes!);
    } else if (f.path != null) {
      content = await File(f.path!).readAsString();
    } else {
      throw Exception(readError);
    }

    final decoded = json.decode(content);
    if (decoded is! Map) throw Exception(invalidFormatError);
    await Repo.instance.importBackup(
      decoded.cast<String, Object?>(),
      replaceAll: replaceAll,
      unsupportedVersionError: unsupportedVersionError,
    );
    return true;
  }
}
