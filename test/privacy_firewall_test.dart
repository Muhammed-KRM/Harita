import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/domain/rules/privacy_firewall.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PrivacyFirewall', () {
    const publicFaction = PoiModel(
      id: 'fac_01',
      tier: PoiTier.faction,
      name: 'Lonca Meydanı',
      shortType: 'Çete Üssü',
      category: 'faction',
      iconKey: 'shield',
      x: 2871,
      y: 1329,
      cell: 'B2',
      visibility: VisibilityScope.player,
      gmStatus: 'Gizli iç çatışma var',
      influenceRadius: 986,
    );

    const publicRemote = PoiModel(
      id: 'rem_01',
      tier: PoiTier.remote,
      name: 'Eski Taş Ocağı',
      shortType: 'Ücra Nokta',
      category: 'remote',
      iconKey: 'flag',
      x: 900,
      y: 1114,
      cell: 'A1',
      visibility: VisibilityScope.player,
      gmSecret: 'Sığınak girişi kuzeyde',
      gmTag: '● Gezgin',
      threat: 'Yüksek',
      lootHint: 'Tıbbi çanta',
      gmNote: 'Tuzak ipi',
    );

    const secretMicro = PoiModel(
      id: 'm_C3_01',
      tier: PoiTier.micro,
      name: 'Gizli Depo',
      shortType: 'Sığınak',
      category: 'shelter',
      iconKey: 'shield',
      x: 4500,
      y: 3000,
      cell: 'C3',
      visibility: VisibilityScope.gmOnly,
      lootHint: 'Silah sandığı',
      threat: 'Yüksek',
      gmNote: 'Sadece GM görür',
    );

    const deletedPublic = PoiModel(
      id: 'del_01',
      tier: PoiTier.micro,
      name: 'Silinmiş Pin',
      shortType: 'Market',
      category: 'food',
      iconKey: 'bag',
      x: 4000,
      y: 2500,
      cell: 'C3',
      visibility: VisibilityScope.player,
      isDeleted: true,
    );

    test('sanitizePoiForPlayer blocks gmOnly and strips all GM fields', () {
      expect(PrivacyFirewall.sanitizePoiForPlayer(secretMicro), isNull);

      final cleanRemote = PrivacyFirewall.sanitizePoiForPlayer(publicRemote)!;
      expect(cleanRemote.name, 'Eski Taş Ocağı');
      expect(cleanRemote.gmSecret, isNull);
      expect(cleanRemote.gmTag, isNull);
      expect(cleanRemote.threat, isNull);
      expect(cleanRemote.lootHint, isNull);
      expect(cleanRemote.gmNote, isNull);

      final cleanFaction = PrivacyFirewall.sanitizePoiForPlayer(publicFaction)!;
      expect(cleanFaction.gmStatus, isNull);
      expect(cleanFaction.influenceRadius, isNull);
    });

    test('buildPlayerVisibleSnapshot excludes gmOnly and deleted POIs', () {
      final state = WorldState.fromBasePois([
        publicFaction,
        publicRemote,
        secretMicro,
        deletedPublic,
      ]);

      final snapshot = PrivacyFirewall.buildPlayerVisibleSnapshot(state);
      expect(snapshot.map((p) => p.id).toSet(), {'fac_01', 'rem_01'});
      for (final p in snapshot) {
        expect(p.gmNote, isNull);
        expect(p.gmSecret, isNull);
        expect(p.gmStatus, isNull);
        expect(p.lootHint, isNull);
        expect(p.threat, isNull);
        expect(p.influenceRadius, isNull);
      }
    });

    test('sanitizeOpForPlayer drops gmOnly ops and strips protected fields', () {
      const gmOp = MapOp(
        opId: 'gm_1',
        ts: 1,
        actorId: 'gm',
        type: MapOpType.addPoi,
        targetId: 'm_C3_01',
        visibility: VisibilityScope.gmOnly,
        after: {'id': 'm_C3_01', 'gmNote': 'Sır'},
      );
      expect(PrivacyFirewall.sanitizeOpForPlayer(gmOp), isNull);

      const playerOp = MapOp(
        opId: 'pl_1',
        ts: 2,
        actorId: 'gm',
        type: MapOpType.updatePoi,
        targetId: 'rem_01',
        visibility: VisibilityScope.player,
        patch: {
          'name': 'Yeni Ad',
          'playerNote': 'Herkes görsün',
          'gmSecret': 'SIZMAMALI',
          'lootHint': 'SIZMAMALI',
          'threat': 'Yüksek',
          'gmNote': 'SIZMAMALI',
        },
      );
      final clean = PrivacyFirewall.sanitizeOpForPlayer(playerOp)!;
      expect(clean.patch!['name'], 'Yeni Ad');
      expect(clean.patch!['playerNote'], 'Herkes görsün');
      expect(clean.patch!.containsKey('gmSecret'), isFalse);
      expect(clean.patch!.containsKey('lootHint'), isFalse);
      expect(clean.patch!.containsKey('threat'), isFalse);
      expect(clean.patch!.containsKey('gmNote'), isFalse);
    });

    test('sanitizeOpForPlayer filters gmOnly items inside batchReveal', () {
      final op = MapOp(
        opId: 'br_1',
        ts: 3,
        actorId: 'gm',
        type: MapOpType.batchReveal,
        targetId: 'cell_C3',
        visibility: VisibilityScope.player,
        after: {
          'scopeLabel': 'C3',
          'pois': [publicRemote.toJson(), secretMicro.toJson()],
        },
      );

      final sanitized = PrivacyFirewall.sanitizeOpForPlayer(op)!;
      final list = sanitized.after!['pois'] as List;
      expect(list.length, 1);
      final first = list.first as Map<String, dynamic>;
      expect(first['id'], 'rem_01');
      expect(first.containsKey('gmSecret'), isFalse);
      expect(first.containsKey('lootHint'), isFalse);
    });
  });
}
