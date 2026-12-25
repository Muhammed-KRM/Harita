import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    final uri = await FilePicker.saveFile(
      dialogTitle: 'Demirboğaz Harita PDF Kaydet',
      fileName: filename,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
    if (uri == null) {
      return const PdfSaveResult(
        saved: false,
        message: 'PDF kaydetme iptal edildi.',
      );
    }
    return PdfSaveResult(
      saved: true,
      message: 'PDF kaydedildi: ${uri.toFilePath()}',
    );
  }

  // Android / iOS: geçici dosyaya yazıp sistem paylaşım/kaydet menüsünü aç.
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'application/pdf', name: filename)],
      subject: filename,
    ),
  );
  return PdfSaveResult(
    saved: true,
    message: 'PDF paylaşım menüsü açıldı ($filename).',
  );
}
