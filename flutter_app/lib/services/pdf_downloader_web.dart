import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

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
) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/pdf'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  Future<void>.delayed(const Duration(seconds: 5), () {
    web.URL.revokeObjectURL(url);
  });
  return PdfDownloadResult(savedLocation: fileName, opened: false);
}
