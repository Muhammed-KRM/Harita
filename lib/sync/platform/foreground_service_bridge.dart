import 'package:demirbogaz_app/sync/platform/platform_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android `SyncForegroundService.kt` ile konuşan güvenli `MethodChannel` köprüsü.
///
/// Windows/Linux/test ortamlarında tüm çağrılar sessizce no-op olur.
class ForegroundServiceBridge {
  ForegroundServiceBridge._();

  static const MethodChannel _channel =
      MethodChannel('com.demirbogaz.map/fg_service');

  static bool get _isSupported => !kIsWeb && isAndroidPlatform;

  static Future<void> start({
    String title = 'Demirboğaz Ortak Harita',
    String body = 'Yerel oda açık (bağlı: 0)',
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('start', {
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      // Test veya servis henüz kaydedilmemişse sessizce geç.
    } on PlatformException {
      // Bildirim izni kapalıysa host sunucuyu engelleme.
    }
  }

  static Future<void> update({
    required int peerCount,
    String title = 'Demirboğaz Ortak Harita',
  }) async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('update', {
        'title': title,
        'body': 'Yerel oda açık (bağlı: $peerCount)',
        'peerCount': peerCount,
      });
    } on MissingPluginException {
      // No-op
    } on PlatformException {
      // No-op
    }
  }

  static Future<void> stop() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on MissingPluginException {
      // No-op
    } on PlatformException {
      // No-op
    }
  }
}
