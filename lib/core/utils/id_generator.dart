import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Benzersiz işlem, POI, aktör ve oda token kimlik üreticisi.
class IdGenerator {
  IdGenerator._();

  static const _actorIdKey = 'demirbogaz_actor_id';
  static const _uuid = Uuid();
  static const _tokenAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  /// Yeni UUID v4 işlem kimliği (`opId`) üretir.
  static String newOpId() => _uuid.v4();

  /// Kullanıcı tarafından eklenen özel POI için benzersiz kimlik üretir.
  static String newPoiId({String prefix = 'custom'}) =>
      '${prefix}_${_uuid.v4().substring(0, 8)}';

  /// Yeni oda kimliği üretir.
  static String newRoomId() => _uuid.v4().substring(0, 8);

  /// Kriptografik rastgele 6–8 karakterlik oda doğrulama token'ı üretir.
  static String newRoomToken({int length = 8}) {
    final rng = Random.secure();
    final chars = List<String>.generate(
      length,
      (_) => _tokenAlphabet[rng.nextInt(_tokenAlphabet.length)],
    );
    return chars.join();
  }

  /// Kalıcı cihaz kısa kimliğini (`actorId`) yükler veya ilk açılışta oluşturur.
  static Future<String> getOrCreateActorId([SharedPreferences? prefs]) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    final existing = store.getString(_actorIdKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final created = 'dev_${_uuid.v4().substring(0, 8)}';
    await store.setString(_actorIdKey, created);
    return created;
  }

  /// Test veya geçici oturumlar için rastgele kısa bir `actorId` üretir.
  static String newTempActorId() => 'dev_${_uuid.v4().substring(0, 8)}';
}
