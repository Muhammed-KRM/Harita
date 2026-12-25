import 'package:material_ui/material_ui.dart';

/// Kamera QR tarayıcısının desteklenmediği platformlar için güvenli yedek ekran.
class QrScannerSheet extends StatelessWidget {
  const QrScannerSheet({super.key});

  static bool get isSupportedOnPlatform => false;

  static Future<String?> show(BuildContext context) async {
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

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Kamera ile QR tarama yalnızca Android cihazlarda desteklenir.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
