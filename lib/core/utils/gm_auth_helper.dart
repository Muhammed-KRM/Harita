import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:demirbogaz_app/domain/models/app_settings.dart';

/// GM Modu şifre doğrulama yardımcısı (tuzlu SHA-256 özet, düz metin karşılaştırma yok).
class GmAuthHelper {
  GmAuthHelper._();

  /// Varsayılan şifre tuzu.
  static const String defaultPasswordSalt = 'demirbogaz_v2_gm_auth_salt_2026';

  /// Varsayılan GM şifresi olan `'Zombi'` (büyük/küçük harf duyarlı) değerinin
  /// `sha256("$salt:$password")` özeti.
  static const String defaultGmPasswordHash =
      '262203e0c9325402780be4910a4514bc1d3b105eeb45435a7c2503a0640f6cd5';

  /// Verilen tuz ve şifreyle SHA-256 hex özeti üretir.
  static String hashPassword({
    required String salt,
    required String password,
  }) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  /// Özel GM şifresi belirlerken rastgele tuzlu SHA-256 çifti üretir.
  static ({String salt, String hash}) hashCustomPassword(String newPassword) {
    final rng = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final salt = base64UrlEncode(saltBytes);
    final hash = hashPassword(salt: salt, password: newPassword);
    return (salt: salt, hash: hash);
  }

  /// Girilen şifreyi (büyük/küçük harf duyarlı) ayarlarda özel şifre varsa ona,
  /// yoksa varsayılan `'Zombi'` tuzlu SHA-256 özetine göre doğrular.
  static bool verifyPassword(String input, AppSettings settings) {
    final customHash = settings.customGmPasswordHash;
    final customSalt = settings.customGmPasswordSalt;
    if (customHash != null &&
        customHash.isNotEmpty &&
        customSalt != null &&
        customSalt.isNotEmpty) {
      final candidate = hashPassword(salt: customSalt, password: input);
      return _constantTimeEquals(candidate, customHash);
    }

    final candidate = hashPassword(salt: defaultPasswordSalt, password: input);
    return _constantTimeEquals(candidate, defaultGmPasswordHash);
  }

  /// Sabit zamanlı string karşılaştırması.
  static bool _constantTimeEquals(String a, String b) {
    final ab = utf8.encode(a);
    final bb = utf8.encode(b);
    if (ab.length != bb.length) return false;
    var diff = 0;
    for (var i = 0; i < ab.length; i++) {
      diff |= ab[i] ^ bb[i];
    }
    return diff == 0;
  }
}
