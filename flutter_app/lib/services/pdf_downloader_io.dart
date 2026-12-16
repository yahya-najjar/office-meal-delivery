import 'dart:io';
import 'package:flutter/services.dart';

class PdfDownloadResult {
  final String savedLocation;
  final bool opened;

  const PdfDownloadResult({
    required this.savedLocation,
    this.opened = false,
  });
}

const MethodChannel _filesChannel = MethodChannel('meal_delivery/files');

String _sanitizeFileName(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  return cleaned.endsWith('.pdf') ? cleaned : '$cleaned.pdf';
}

Future<PdfDownloadResult> downloadPdfBytes(
  Uint8List bytes,
  String fileName,
) async {
  final safeName = _sanitizeFileName(fileName);

  if (Platform.isAndroid) {
    final res = await _filesChannel.invokeMapMethod<String, dynamic>(
      'saveAndOpenPdf',
      {
        'fileName': safeName,
        'bytes': bytes,
      },
    );
    final savedPath = (res?['savedPath'] as String?) ?? 'Downloads/$safeName';
    final opened = res?['opened'] == true;
    return PdfDownloadResult(savedLocation: savedPath, opened: opened);
  }

  Directory targetDir;
  if (Platform.isWindows) {
    final profile = Platform.environment['USERPROFILE'];
    final downloads =
        profile != null ? Directory('$profile\\Downloads') : Directory.systemTemp;
    targetDir = await downloads.exists() ? downloads : Directory.systemTemp;
  } else {
    final home = Platform.environment['HOME'];
    final downloads =
        home != null ? Directory('$home/Downloads') : Directory.systemTemp;
    targetDir = await downloads.exists() ? downloads : Directory.systemTemp;
  }

  final file = File('${targetDir.path}${Platform.pathSeparator}$safeName');
  await file.writeAsBytes(bytes, flush: true);

  bool opened = false;
  try {
    if (Platform.isWindows) {
      await Process.start('cmd', ['/c', 'start', '', file.path]);
      opened = true;
    } else if (Platform.isMacOS) {
      await Process.start('open', [file.path]);
      opened = true;
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [file.path]);
      opened = true;
    }
  } catch (_) {
    opened = false;
  }

  return PdfDownloadResult(savedLocation: file.path, opened: opened);
}
