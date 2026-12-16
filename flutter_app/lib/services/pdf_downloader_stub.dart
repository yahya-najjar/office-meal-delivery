import 'dart:typed_data';

class PdfDownloadResult {
  final String savedLocation;
  final bool opened;

  const PdfDownloadResult({
    required this.savedLocation,
    this.opened = false,
  });
}

Future<PdfDownloadResult> downloadPdfBytes(
  Uint8List bytes,
  String fileName,
) {
  throw UnsupportedError('PDF download is not supported on this platform.');
}
