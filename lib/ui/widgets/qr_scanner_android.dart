import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Android cihazlarda kamera ile `ws://ip:port|token` QR kodu okuyan tam ekran
/// tarayıcı. Windows / masaüstü platformlarda kamera kanalına dokunmadan güvenli
/// yedek mesaj gösterir.
class QrScannerSheet extends StatefulWidget {
  const QrScannerSheet({super.key});

  static bool get isSupportedOnPlatform => Platform.isAndroid;

  static Future<String?> show(BuildContext context) {
    if (!Platform.isAndroid) {
      return showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('QR Tarayıcı'),
          content: const Text(
            'Kamera ile QR tarama yalnızca Android cihazlarda kullanılabilir. '
            'Lütfen IP:Port ve oda kodunu elle girin.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    }

    return Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrScannerSheet()),
    );
  }

  @override
  State<QrScannerSheet> createState() => _QrScannerSheetState();
}

class _QrScannerSheetState extends State<QrScannerSheet> {
  bool _handled = false;

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) {
      return Scaffold(
        appBar: AppBar(title: const Text('QR Tara')),
        body: const Center(
          child: Text('Kamera QR tarama yalnızca Android üzerinde aktiftir.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Oda QR Kodunu Tara'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_handled) return;
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue;
                if (raw != null && raw.trim().isNotEmpty) {
                  _handled = true;
                  Navigator.of(context).pop(raw.trim());
                  return;
                }
              }
            },
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white, width: 3),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            right: 24,
            bottom: 36,
            child: Text(
              'Host cihazdaki QR kodu karenin içine hizalayın.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}
