import 'package:demirbogaz_app/core/utils/gm_auth_helper.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/models/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GmAuthHelper', () {
    const defaultSettings = AppSettings();

    test('default settings lock edit mode and start in player role', () {
      expect(defaultSettings.editLocked, isTrue);
      expect(defaultSettings.rememberGmSession, isFalse);
      expect(defaultSettings.initialRoleMode, RoleMode.player);
    });

    test('rememberGmSession == true starts in gm role', () {
      const remembered = AppSettings(rememberGmSession: true);
      expect(remembered.initialRoleMode, RoleMode.gm);
    });

    test('verifies exact case-sensitive default password Zombi via SHA-256', () {
      expect(GmAuthHelper.verifyPassword('Zombi', defaultSettings), isTrue);
      expect(GmAuthHelper.verifyPassword('zombi', defaultSettings), isFalse);
      expect(GmAuthHelper.verifyPassword('ZOMBI', defaultSettings), isFalse);
      expect(GmAuthHelper.verifyPassword('Zombi ', defaultSettings), isFalse);
      expect(GmAuthHelper.verifyPassword('yanlis', defaultSettings), isFalse);
      expect(GmAuthHelper.verifyPassword('', defaultSettings), isFalse);
    });

    test('custom password overrides default Zombi hash with unique salt', () {
      final pairA = GmAuthHelper.hashCustomPassword('Masa42');
      final pairB = GmAuthHelper.hashCustomPassword('Masa42');
      expect(pairA.salt, isNot(equals(pairB.salt)));
      expect(pairA.hash, isNot(equals(pairB.hash)));

      final customSettings = defaultSettings.copyWith(
        customGmPasswordSalt: pairA.salt,
        customGmPasswordHash: pairA.hash,
      );

      expect(GmAuthHelper.verifyPassword('Masa42', customSettings), isTrue);
      expect(GmAuthHelper.verifyPassword('masa42', customSettings), isFalse);
      expect(GmAuthHelper.verifyPassword('Zombi', customSettings), isFalse);
    });
  });
}
