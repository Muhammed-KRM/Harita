import 'dart:io';

import 'package:demirbogaz_app/core/command/op_log_engine.dart';
import 'package:demirbogaz_app/core/command/undo_redo_controller.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/data/base_db_loader.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PoiModel samplePoi({
    String id = 'p_1',
    String name = 'Anadolu Eczanesi',
    double x = 4500,
    double y = 3000,
    VisibilityScope visibility = VisibilityScope.player,
    String? gmNote = 'Gizli kasa',
    String? lootHint = 'Bandaj x3',
    String? threat = 'Orta',
  }) {
    return PoiModel(
      id: id,
      tier: PoiTier.micro,
      name: name,
      shortType: 'Eczane',
      category: 'health',
      iconKey: 'cross',
      x: x,
      y: y,
      cell: 'C3',
      visibility: visibility,
      gmNote: gmNote,
      lootHint: lootHint,
      threat: threat,
    );
  }

  group('BaseDbLoader real schema', () {
    test('parses real assets/data/demirbogaz_v2_db.json counts accurately', () {
      final raw = File('assets/data/demirbogaz_v2_db.json').readAsStringSync();
      final db = const BaseDbLoader().parseJson(raw);

      expect(db.width, 9000);
      expect(db.height, 6000);
      expect(db.pois.where((p) => p.tier == PoiTier.faction).length, 10);
      expect(db.pois.where((p) => p.tier == PoiTier.major).length, 40);
      expect(db.pois.where((p) => p.tier == PoiTier.remote).length, 7);
      expect(db.pois.where((p) => p.tier == PoiTier.micro).length, 363);
      expect(db.metroLines.length, 5);
      expect(db.metroLines.map((l) => l.id).toSet(),
          {'M1', 'M2', 'M3', 'M4', 'M5'});
      expect(db.metroLines.firstWhere((l) => l.id == 'M5').isLoop, isTrue);
      expect(db.metroStations.length, 30);
      expect(db.agParks.length, 8);
      expect(db.geoLabels.length, 19);
    });
  });

  group('OpLogEngine', () {
    test('supports add, update (gm_* preserved), move, toggleLooted, delete, partyToken',
        () {
      var state = WorldState.fromBasePois([samplePoi()]);

      // 1) addPoi
      final added = samplePoi(id: 'p_new', name: 'Güneş Eczanesi', gmNote: 'Tuzak');
      state = OpLogEngine.applySingle(
        state,
        MapOp(
          opId: 'op_1',
          ts: 1,
          actorId: 'a1',
          type: MapOpType.addPoi,
          targetId: added.id,
          after: added.toJson(),
        ),
      );
      expect(state.poisById['p_new']?.isDeleted, isFalse);

      // 2) partial patch updatePoi with preserveGmFieldsOnUpdate=true
      state = OpLogEngine.applySingle(
        state,
        const MapOp(
          opId: 'op_2',
          ts: 2,
          actorId: 'p1',
          type: MapOpType.updatePoi,
          targetId: 'p_new',
          patch: {
            'name': 'Yeni Güneş Eczanesi',
            'playerNote': 'Cam kırık',
            'gmNote': null, // istemci ezmeye çalışsa bile korunmalı
            'lootHint': 'SAHTE',
            'threat': 'Düşük',
            'visibility': 'player',
          },
        ),
        preserveGmFieldsOnUpdate: true,
      );
      final updated = state.poisById['p_new']!;
      expect(updated.name, 'Yeni Güneş Eczanesi');
      expect(updated.playerNote, 'Cam kırık');
      expect(updated.gmNote, 'Tuzak');
      expect(updated.lootHint, 'Bandaj x3');
      expect(updated.threat, 'Orta');

      // 3) movePoi recalculates cell
      state = OpLogEngine.applySingle(
        state,
        const MapOp(
          opId: 'op_3',
          ts: 3,
          actorId: 'a1',
          type: MapOpType.movePoi,
          targetId: 'p_new',
          before: {'x': 4500, 'y': 3000, 'cell': 'C3'},
          after: {'x': 100, 'y': 100},
        ),
      );
      expect(state.poisById['p_new']!.x, 100);
      expect(state.poisById['p_new']!.y, 100);
      expect(state.poisById['p_new']!.cell, 'A1');

      // 4) toggleLooted
      state = OpLogEngine.applySingle(
        state,
        const MapOp(
          opId: 'op_4',
          ts: 4,
          actorId: 'a1',
          type: MapOpType.toggleLooted,
          targetId: 'p_new',
          before: {'isLooted': false},
          after: {'isLooted': true},
        ),
      );
      expect(state.poisById['p_new']!.isLooted, isTrue);

      // 5) movePartyToken
      expect(state.partyToken.x, MapConstants.defaultPartyTokenX);
      expect(state.partyToken.y, MapConstants.defaultPartyTokenY);
      expect(state.partyToken.cell, 'C3');
      state = OpLogEngine.applySingle(
        state,
        const MapOp(
          opId: 'op_5',
          ts: 5,
          actorId: 'a1',
          type: MapOpType.movePartyToken,
          targetId: MapConstants.partyTokenTargetId,
          before: {'x': 4500, 'y': 3000, 'cell': 'C3'},
          after: {'x': 8000, 'y': 5000},
        ),
      );
      expect(state.partyToken.cell, 'E5');

      // 6) deletePoi uses tombstone soft-delete
      state = OpLogEngine.applySingle(
        state,
        MapOp(
          opId: 'op_6',
          ts: 6,
          actorId: 'a1',
          type: MapOpType.deletePoi,
          targetId: 'p_new',
          before: state.poisById['p_new']!.toJson(),
        ),
      );
      expect(state.poisById['p_new']!.isDeleted, isTrue);

      // 7) idempotency: duplicate opId ignored
      final same = OpLogEngine.applySingle(
        state,
        const MapOp(
          opId: 'op_4',
          ts: 99,
          actorId: 'a1',
          type: MapOpType.toggleLooted,
          targetId: 'p_new',
          after: {'isLooted': false},
        ),
      );
      expect(same.poisById['p_new']!.isLooted, isTrue);
    });

    test('batchReveal atomically reveals and inverts back', () {
      final p1 = samplePoi(id: 'm1', visibility: VisibilityScope.gmOnly);
      final p2 = samplePoi(id: 'm2', visibility: VisibilityScope.gmOnly);
      var state = WorldState.fromBasePois([p1, p2]);

      final op = const MapOp(
        opId: 'br_1',
        ts: 10,
        actorId: 'gm',
        type: MapOpType.batchReveal,
        targetId: 'cell_C3',
        before: {
          'scopeLabel': 'C3',
          'previousVisibilities': {'m1': 'gmOnly', 'm2': 'gmOnly'},
        },
        after: {
          'scopeLabel': 'C3',
          'ids': ['m1', 'm2'],
          'visibility': 'player',
        },
      );

      state = OpLogEngine.applySingle(state, op);
      expect(state.poisById['m1']!.visibility, VisibilityScope.player);
      expect(state.poisById['m2']!.visibility, VisibilityScope.player);

      final inverse = OpLogEngine.invert(op, newOpId: 'br_1_inv', actorId: 'gm');
      state = OpLogEngine.applySingle(state, inverse);
      expect(state.poisById['m1']!.visibility, VisibilityScope.gmOnly);
      expect(state.poisById['m2']!.visibility, VisibilityScope.gmOnly);
    });
  });

  group('UndoRedoController & LocalStorageService', () {
    late Directory tmpDir;
    late LocalStorageService storage;

    setUp(() async {
      tmpDir = await Directory.systemTemp.createTemp('demirbogaz_test_');
      storage = LocalStorageService(baseDirectory: tmpDir);
    });

    tearDown(() async {
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    });

    test('undo appends inverseOf line without deleting previous lines', () async {
      final scope = LocalStorageService.campaignScope('test_camp');
      final controller = UndoRedoController(
        initialState: WorldState.fromBasePois([samplePoi()], partyToken: PartyTokenModel.initial()),
        actorId: 'dev_a',
        onPersistOp: (op) => storage.appendOp(scope, op),
      );

      final deleteOp = MapOp(
        opId: 'del_1',
        ts: 100,
        actorId: 'dev_a',
        type: MapOpType.deletePoi,
        targetId: 'p_1',
        before: samplePoi().toJson(),
      );

      await controller.pushAndExecute(deleteOp);
      expect(controller.state.poisById['p_1']!.isDeleted, isTrue);

      final undoRes = await controller.undo();
      expect(undoRes.outcome, UndoOutcome.success);
      expect(undoRes.inverseOp?.inverseOf, 'del_1');
      expect(controller.state.poisById['p_1']!.isDeleted, isFalse);

      // JSONL append-only: 2 satır olmalı (silme + ters işlem)
      expect(await storage.countOpLines(scope), 2);

      // Redo tekrar uygular (3. satır eklenir)
      await controller.redo();
      expect(controller.state.poisById['p_1']!.isDeleted, isTrue);
      expect(await storage.countOpLines(scope), 3);

      // Diskten yeniden oynatma aynı sonucu verir
      final stored = await storage.readSnapshotAndOps(scope);
      final replayed = OpLogEngine.replay(
        WorldState.fromBasePois([samplePoi()]),
        stored.ops,
      );
      expect(replayed.poisById['p_1']!.isDeleted, isTrue);
    });

    test('actor-safe undo refuses to overwrite newer edit by another actor', () async {
      final controller = UndoRedoController(
        initialState: WorldState.fromBasePois([samplePoi()]),
        actorId: 'player_1',
      );

      await controller.pushAndExecute(
        const MapOp(
          opId: 'u1',
          ts: 1,
          actorId: 'player_1',
          type: MapOpType.updatePoi,
          targetId: 'p_1',
          before: {'name': 'Anadolu Eczanesi'},
          patch: {'name': 'P1 Adı'},
        ),
      );
      await controller.applyRemoteOp(
        const MapOp(
          opId: 'u2',
          ts: 2,
          actorId: 'player_2',
          type: MapOpType.updatePoi,
          targetId: 'p_1',
          before: {'name': 'P1 Adı'},
          patch: {'name': 'P2 Adı'},
        ),
        2,
      );

      final res = await controller.undo();
      expect(res.outcome, UndoOutcome.conflictOtherActor);
      expect(controller.state.poisById['p_1']!.name, 'P2 Adı');
    });

    test('optimistic client op rolls back cleanly on OP_REJECT', () async {
      final persisted = <MapOp>[];
      final controller = UndoRedoController(
        initialState: WorldState.fromBasePois([samplePoi()]),
        actorId: 'client_1',
        onPersistOp: (op) async => persisted.add(op),
      );

      final optimistic = MapOp(
        opId: 'opt_1',
        ts: 10,
        actorId: 'client_1',
        type: MapOpType.toggleLooted,
        targetId: 'p_1',
        before: {'isLooted': false},
        after: {'isLooted': true},
      );

      controller.stageOptimistic(optimistic);
      expect(controller.state.poisById['p_1']!.isLooted, isTrue);
      expect(persisted, isEmpty);

      expect(controller.rollbackPending('opt_1'), isTrue);
      expect(controller.state.poisById['p_1']!.isLooted, isFalse);
      expect(persisted, isEmpty);
    });

    test('enforces max 200 undo history steps', () async {
      final controller = UndoRedoController(
        initialState: WorldState.fromBasePois([samplePoi()]),
        actorId: 'dev_a',
      );
      for (var i = 0; i < 235; i++) {
        await controller.pushAndExecute(
          MapOp(
            opId: 'op_$i',
            ts: i,
            actorId: 'dev_a',
            type: MapOpType.toggleLooted,
            targetId: 'p_1',
            before: {'isLooted': i.isOdd},
            after: {'isLooted': i.isEven},
          ),
        );
      }
      expect(controller.undoCount, MapConstants.maxUndoHistory);
    });

    test('skips corrupt trailing line and compacts atomically', () async {
      final scope = LocalStorageService.campaignScope('corrupt_test');
      final op = MapOp(
        opId: 'good_1',
        ts: 1,
        actorId: 'a1',
        type: MapOpType.addPoi,
        targetId: 'p_good',
        after: samplePoi(id: 'p_good').toJson(),
      );
      await storage.appendOp(scope, op);
      final file = await storage.getOpsFileForDebug(scope);
      await file.writeAsString('{"opId": "broken_half', mode: FileMode.append);

      final loaded = await storage.readSnapshotAndOps(scope);
      expect(loaded.ops.length, 1);
      expect(loaded.ops.first.opId, 'good_1');

      final world = OpLogEngine.replay(
        WorldState.fromBasePois(const []),
        loaded.ops,
      );
      await storage.compactOps(scope, world);

      final afterCompact = await storage.readSnapshotAndOps(scope);
      expect(afterCompact.snapshot?.poisById['p_good']?.name, 'Anadolu Eczanesi');
      expect(afterCompact.ops, isEmpty);

      // Export & import backup
      final backup = await storage.exportBackupJson(scope, currentWorldState: world);
      final otherScope = LocalStorageService.campaignScope('restored');
      final restored = await storage.importBackupJson(otherScope, backup);
      expect(restored.snapshot?.poisById['p_good']?.id, 'p_good');
    });
  });
}
