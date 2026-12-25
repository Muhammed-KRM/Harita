import 'dart:io';

import 'package:demirbogaz_app/core/command/undo_redo_controller.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/sync_models.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:demirbogaz_app/sync/lan/local_ip_selector.dart';
import 'package:demirbogaz_app/sync/sync_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> waitUntil(
    bool Function() predicate, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (predicate()) return;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    fail('Koşul zaman aşımına uğradı.');
  }

  group('LocalIpSelector', () {
    test('prioritizes hotspot interfaces and excludes vpn/cellular/loopback', () {
      expect(LocalIpSelector.scoreCandidate('lo', '127.0.0.1'), isNull);
      expect(LocalIpSelector.scoreCandidate('tun0', '10.8.0.2'), isNull);
      expect(LocalIpSelector.scoreCandidate('rmnet_data0', '10.123.45.6'), isNull);
      expect(LocalIpSelector.scoreCandidate('wlan0', '169.254.1.2'), isNull);

      final hotspotIp = LocalIpSelector.scoreCandidate('ap0', '192.168.43.1')!;
      final swlanIp = LocalIpSelector.scoreCandidate('swlan0', '192.168.50.1')!;
      final wifiIp = LocalIpSelector.scoreCandidate('wlan0', '192.168.1.35')!;
      final ethIp = LocalIpSelector.scoreCandidate('eth0', '192.168.1.40')!;

      expect(hotspotIp, greaterThan(wifiIp));
      expect(swlanIp, greaterThan(wifiIp));
      expect(wifiIp, greaterThan(ethIp));
    });
  });

  group('Loopback LAN WebSocket Sync Protocol', () {
    late Directory tmpDir;
    late LocalStorageService hostStorage;
    late LocalStorageService p1Storage;
    late LocalStorageService p2Storage;

    late UndoRedoController hostUndo;
    late UndoRedoController p1Undo;
    late UndoRedoController p2Undo;

    late SyncManager hostManager;
    late SyncManager p1Manager;
    late SyncManager p2Manager;

    final p1Rejects = <String>[];
    final p1Pings = <PingMarker>[];
    final p2Pings = <PingMarker>[];

    const publicPoi = PoiModel(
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
      gmSecret: 'Gezgin sığınağı',
      gmTag: '● Gezgin',
      threat: 'Yüksek',
      lootHint: 'Tıbbi çanta',
      gmNote: 'Tuzaklı giriş',
    );

    const secretPoi = PoiModel(
      id: 'm_C3_01',
      tier: PoiTier.micro,
      name: 'Gizli Eczane',
      shortType: 'Eczane',
      category: 'health',
      iconKey: 'cross',
      x: 4500,
      y: 3000,
      cell: 'C3',
      visibility: VisibilityScope.gmOnly,
      lootHint: 'Antibiyotik',
      threat: 'Orta',
      gmNote: 'Sadece GM',
    );

    const secretBatchPoi = PoiModel(
      id: 'm_C3_02',
      tier: PoiTier.micro,
      name: 'Gizli Nalbur',
      shortType: 'Nalbur',
      category: 'hardware',
      iconKey: 'wrench',
      x: 4600,
      y: 3100,
      cell: 'C3',
      visibility: VisibilityScope.gmOnly,
      lootHint: 'Alet seti',
      threat: 'Düşük',
    );

    setUp(() async {
      p1Rejects.clear();
      p1Pings.clear();
      p2Pings.clear();
      tmpDir = await Directory.systemTemp.createTemp('demirbogaz_sync_');
      hostStorage = LocalStorageService(baseDirectory: Directory('${tmpDir.path}/host'));
      p1Storage = LocalStorageService(baseDirectory: Directory('${tmpDir.path}/p1'));
      p2Storage = LocalStorageService(baseDirectory: Directory('${tmpDir.path}/p2'));

      hostUndo = UndoRedoController(
        initialState: WorldState.fromBasePois([publicPoi, secretPoi, secretBatchPoi]),
        actorId: 'gm_host',
      );
      p1Undo = UndoRedoController(
        initialState: WorldState.fromBasePois(const []),
        actorId: 'player_1',
      );
      p2Undo = UndoRedoController(
        initialState: WorldState.fromBasePois(const []),
        actorId: 'player_2',
      );

      hostManager = SyncManager(
        undoRedo: hostUndo,
        storageService: hostStorage,
        deviceId: 'gm_host',
        displayName: 'GM',
      );
      p1Manager = SyncManager(
        undoRedo: p1Undo,
        storageService: p1Storage,
        deviceId: 'player_1',
        displayName: 'Oyuncu 1',
        onOpRejected: (reason, _) => p1Rejects.add(reason),
        onPingReceived: p1Pings.add,
      );
      p2Manager = SyncManager(
        undoRedo: p2Undo,
        storageService: p2Storage,
        deviceId: 'player_2',
        displayName: 'Oyuncu 2',
        onPingReceived: p2Pings.add,
      );
    });

    tearDown(() async {
      await p1Manager.dispose();
      await p2Manager.dispose();
      await hostManager.dispose();
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    });

    test(
        'HELLO, WELCOME_FULL_SYNC, OP_PROPOSE/COMMIT, OP_REJECT rollback, '
        'gm_* guard, gmOnly block, UPSERT/BATCH_UPSERT/HIDE, UNDO, PING',
        () async {
      // 1) Start Host on ephemeral loopback port (no mDNS / no Android FG service)
      final session = await hostManager.startHosting(
        EditPolicy.gmOnly,
        port: 0,
        bindAddress: '127.0.0.1',
        roomId: 'room_test',
        roomToken: 'TOK12345',
        enableMdns: false,
        enableForegroundService: false,
      );
      final wsUrl = 'ws://127.0.0.1:${session.hostPort}';

      // 2) Clients join with HELLO -> WELCOME_FULL_SYNC (playerVisibleSnapshot)
      await p1Manager.joinLan(wsUrl, 'TOK12345');
      await p2Manager.joinLan(wsUrl, 'TOK12345');

      await waitUntil(
        () =>
            p1Undo.committedState.poisById.containsKey('rem_01') &&
            p2Undo.committedState.poisById.containsKey('rem_01'),
      );

      // Privacy firewall: secretPoi MUST NOT be in client snapshot, GM fields stripped
      expect(p1Undo.committedState.poisById.containsKey('m_C3_01'), isFalse);
      final p1Remote = p1Undo.committedState.poisById['rem_01']!;
      expect(p1Remote.gmSecret, isNull);
      expect(p1Remote.gmTag, isNull);
      expect(p1Remote.threat, isNull);
      expect(p1Remote.lootHint, isNull);
      expect(p1Remote.gmNote, isNull);

      // 3) gmOnly policy rejects OP_PROPOSE and rolls back optimistic state
      final rejectedOp = MapOp(
        opId: 'rej_1',
        ts: 1,
        actorId: 'player_1',
        type: MapOpType.updatePoi,
        targetId: 'rem_01',
        before: {'name': 'Eski Taş Ocağı'},
        patch: {'name': 'İzinsiz Ad'},
      );
      await p1Manager.proposeLocalOp(rejectedOp);
      expect(p1Undo.state.poisById['rem_01']!.name, 'İzinsiz Ad');

      await waitUntil(() => p1Rejects.contains(SyncError.editLockedByHost));
      await waitUntil(() => p1Undo.state.poisById['rem_01']!.name == 'Eski Taş Ocağı');
      expect(hostUndo.committedState.poisById['rem_01']!.name, 'Eski Taş Ocağı');

      // 4) Switch to collaborative -> OP_PROPOSE -> OP_COMMIT & gm_* non-clobber guard
      hostManager.updatePolicy(EditPolicy.collaborative);
      await waitUntil(() => p1Manager.session.editPolicy == EditPolicy.collaborative);

      final patchOp = MapOp(
        opId: 'ok_patch_1',
        ts: 2,
        actorId: 'player_1',
        type: MapOpType.updatePoi,
        targetId: 'rem_01',
        before: {'name': 'Eski Taş Ocağı'},
        patch: {
          'name': 'Taş Ocağı Kampı',
          'playerNote': 'Temiz alan',
          'gmNote': null,
          'gmSecret': 'CLOBBERED',
          'lootHint': 'CLOBBERED',
          'threat': 'Düşük',
        },
      );
      await p1Manager.proposeLocalOp(patchOp);

      await waitUntil(
        () =>
            hostUndo.committedState.poisById['rem_01']!.name == 'Taş Ocağı Kampı' &&
            p2Undo.committedState.poisById['rem_01']!.name == 'Taş Ocağı Kampı',
      );
      // Host gm_* fields preserved!
      final hostRemote = hostUndo.committedState.poisById['rem_01']!;
      expect(hostRemote.playerNote, 'Temiz alan');
      expect(hostRemote.gmNote, 'Tuzaklı giriş');
      expect(hostRemote.gmSecret, 'Gezgin sığınağı');
      expect(hostRemote.lootHint, 'Tıbbi çanta');
      expect(hostRemote.threat, 'Yüksek');
      // Client never sees gm_* fields!
      expect(p2Undo.committedState.poisById['rem_01']!.gmSecret, isNull);

      // 5) Host adds gmOnly POI -> blocked from clients
      final secretAdd = MapOp(
        opId: 'gm_add_1',
        ts: 3,
        actorId: 'gm_host',
        type: MapOpType.addPoi,
        targetId: 'secret_99',
        visibility: VisibilityScope.gmOnly,
        after: const PoiModel(
          id: 'secret_99',
          tier: PoiTier.micro,
          name: 'Gizli Tuzak',
          shortType: 'Gözcü',
          category: 'remote',
          iconKey: 'flag',
          x: 2000,
          y: 2000,
          cell: 'B2',
          visibility: VisibilityScope.gmOnly,
        ).toJson(),
      );
      await hostManager.proposeLocalOp(secretAdd);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(hostUndo.committedState.poisById.containsKey('secret_99'), isTrue);
      expect(p1Undo.committedState.poisById.containsKey('secret_99'), isFalse);
      expect(p2Undo.committedState.poisById.containsKey('secret_99'), isFalse);

      // 6) Host reveals secretPoi (gmOnly -> player) -> UPSERT_POI
      final revealOp = const MapOp(
        opId: 'rev_1',
        ts: 4,
        actorId: 'gm_host',
        type: MapOpType.updatePoi,
        targetId: 'm_C3_01',
        visibility: VisibilityScope.player,
        before: {'visibility': 'gmOnly'},
        patch: {'visibility': 'player'},
      );
      await hostManager.proposeLocalOp(revealOp);
      await waitUntil(() => p1Undo.committedState.poisById.containsKey('m_C3_01'));
      expect(p1Undo.committedState.poisById['m_C3_01']!.name, 'Gizli Eczane');
      expect(p1Undo.committedState.poisById['m_C3_01']!.lootHint, isNull);
      expect(p1Undo.committedState.poisById['m_C3_01']!.gmNote, isNull);

      // 7) Host batch reveals C3 -> BATCH_UPSERT_POI
      final batchOp = const MapOp(
        opId: 'batch_1',
        ts: 5,
        actorId: 'gm_host',
        type: MapOpType.batchReveal,
        targetId: 'cell_C3',
        visibility: VisibilityScope.player,
        before: {
          'scopeLabel': 'C3',
          'previousVisibilities': {'m_C3_02': 'gmOnly'},
        },
        after: {
          'scopeLabel': 'C3',
          'ids': ['m_C3_02'],
          'visibility': 'player',
        },
      );
      await hostManager.proposeLocalOp(batchOp);
      await waitUntil(() => p2Undo.committedState.poisById.containsKey('m_C3_02'));
      expect(p2Undo.committedState.poisById['m_C3_02']!.lootHint, isNull);

      // 8) Host hides m_C3_01 (player -> gmOnly) -> HIDE_POI
      final hideOp = const MapOp(
        opId: 'hide_1',
        ts: 6,
        actorId: 'gm_host',
        type: MapOpType.updatePoi,
        targetId: 'm_C3_01',
        visibility: VisibilityScope.gmOnly,
        before: {'visibility': 'player'},
        patch: {'visibility': 'gmOnly'},
      );
      await hostManager.proposeLocalOp(hideOp);
      await waitUntil(() => !p1Undo.committedState.poisById.containsKey('m_C3_01'));

      // 9) Host broadcasts OP_UNDO_SYNC
      final undoInverse = const MapOp(
        opId: 'undo_inv_1',
        ts: 7,
        actorId: 'gm_host',
        type: MapOpType.updatePoi,
        targetId: 'rem_01',
        visibility: VisibilityScope.player,
        patch: {'name': 'Eski Taş Ocağı'},
        inverseOf: 'ok_patch_1',
      );
      hostManager.broadcastUndo('ok_patch_1', undoInverse);
      await waitUntil(() => p1Undo.committedState.poisById['rem_01']!.name == 'Eski Taş Ocağı');
      await waitUntil(() => p2Undo.committedState.poisById['rem_01']!.name == 'Eski Taş Ocağı');

      // 10) PING_MARKER broadcast across peers
      p1Manager.sendPing(4500, 3000);
      await waitUntil(() => p2Pings.isNotEmpty && p1Pings.isNotEmpty);
      expect(p2Pings.first.x, 4500);
      expect(p2Pings.first.y, 3000);
    });
  });
}
