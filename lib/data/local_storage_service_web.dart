import 'dart:convert';

import 'package:demirbogaz_app/data/local_storage_service_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';

export 'package:demirbogaz_app/data/local_storage_service_types.dart'
    show StoredScopeData;

/// Web ortamı için bellek içi Op-Log ve snapshot deposu.
class LocalStorageService {
  final Map<String, WorldState?> _snapshots = {};
  final Map<String, List<MapOp>> _opsByScope = {};

  LocalStorageService({Object? baseDirectory});

  static String campaignScope(String campaignId) =>
      'ops_${sanitizeStorageId(campaignId)}';

  static String roomScope(String roomId) =>
      'room_${sanitizeStorageId(roomId)}';

  Future<StoredScopeData> readSnapshotAndOps(String scopeId) async {
    final key = sanitizeStorageId(scopeId);
    final ops = List<MapOp>.unmodifiable(_opsByScope[key] ?? const []);
    return StoredScopeData(snapshot: _snapshots[key], ops: ops);
  }

  Future<void> appendOp(String scopeId, MapOp op) async {
    final key = sanitizeStorageId(scopeId);
    _opsByScope.putIfAbsent(key, () => <MapOp>[]).add(op);
  }

  Future<void> compactOps(String scopeId, WorldState worldState) async {
    final key = sanitizeStorageId(scopeId);
    _snapshots[key] = worldState;
    _opsByScope[key] = <MapOp>[];
  }

  Future<String> exportBackupJson(
    String scopeId, {
    WorldState? currentWorldState,
  }) async {
    final stored = await readSnapshotAndOps(scopeId);
    final payload = {
      'backupVersion': 1,
      'scopeId': sanitizeStorageId(scopeId),
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'snapshot': (currentWorldState ?? stored.snapshot)?.toSnapshotJson(),
      'ops': stored.ops.map((o) => o.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<StoredScopeData> importBackupJson(
    String scopeId,
    String rawJson,
  ) async {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    WorldState? snapshot;
    final rawSnap = decoded['snapshot'];
    if (rawSnap is Map) {
      snapshot = WorldState.fromSnapshotJson(Map<String, dynamic>.from(rawSnap));
    }

    final ops = <MapOp>[];
    final rawOps = decoded['ops'];
    if (rawOps is List) {
      for (final item in rawOps) {
        if (item is Map) {
          ops.add(MapOp.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    await wipeScope(scopeId);
    final key = sanitizeStorageId(scopeId);
    if (snapshot != null) {
      _snapshots[key] = snapshot;
    }
    _opsByScope[key] = List<MapOp>.from(ops);

    return StoredScopeData(snapshot: snapshot, ops: ops);
  }

  Future<void> wipeScope(String scopeId) async {
    final key = sanitizeStorageId(scopeId);
    _snapshots.remove(key);
    _opsByScope.remove(key);
  }

  Future<List<String>> listCampaignIds() async {
    final ids = <String>{'default'};
    for (final key in {..._snapshots.keys, ..._opsByScope.keys}) {
      if (key.startsWith('ops_') && key.length > 4) {
        ids.add(key.substring(4));
      }
    }
    final sorted = ids.toList()..sort();
    return sorted;
  }

  Future<int> countOpLines(String scopeId) async {
    final key = sanitizeStorageId(scopeId);
    return _opsByScope[key]?.length ?? 0;
  }
}
