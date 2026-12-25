import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Platforma uygun PDF kaydetme / paylaşma sonucu.
class PdfSaveResult {
  final bool saved;
  final String message;

  const PdfSaveResult({required this.saved, required this.message});
}

Future<PdfSaveResult> saveOrDownloadPdf({
  required Uint8List bytes,
  required String filename,
}) async {
  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: 'application/pdf'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  // Tarayıcının indirmeyi başlatması için URL'yi kısa gecikmeyle serbest bırak.
  Future<void>.delayed(
    const Duration(seconds: 2),
    () => web.URL.revokeObjectURL(url),
  );
  return PdfSaveResult(
    saved: true,
    message: 'PDF indiriliyor: $filename',
  );
}
