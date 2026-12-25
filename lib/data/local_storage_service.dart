import 'dart:convert';
import 'dart:io';

import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';
import 'package:path_provider/path_provider.dart';

/// Kampanya veya oda kapsamı için diskten okunan snapshot + ops paketi.
class StoredScopeData {
  final WorldState? snapshot;
  final List<MapOp> ops;

  const StoredScopeData({
    this.snapshot,
    this.ops = const [],
  });
}

/// Kampanya (`campaign_<id>`) ve oda (`room_<id>`) bazlı append-only JSONL
/// Op-Log ve atomik `compactOps()` snapshot deposu.
class LocalStorageService {
  final Directory? _overrideDir;

  LocalStorageService({Directory? baseDirectory})
      : _overrideDir = baseDirectory;

  static String campaignScope(String campaignId) =>
      'ops_${_sanitizeId(campaignId)}';

  static String roomScope(String roomId) => 'room_${_sanitizeId(roomId)}';

  static String _sanitizeId(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return cleaned.isEmpty ? 'default' : cleaned;
  }

  Future<Directory> _resolveDir() async {
    if (_overrideDir != null) {
      if (!await _overrideDir.exists()) {
        await _overrideDir.create(recursive: true);
      }
      return _overrideDir;
    }
    final dir = await getApplicationDocumentsDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _opsFile(String scopeId) async {
    final dir = await _resolveDir();
    return File('${dir.path}/demirbogaz_${_sanitizeId(scopeId)}.jsonl');
  }

  Future<File> _snapshotFile(String scopeId) async {
    final dir = await _resolveDir();
    return File('${dir.path}/snapshot_${_sanitizeId(scopeId)}.json');
  }

  /// Varsa `snapshot_<scopeId>.json` dosyasını ve ardından bozuk satırları
  /// güvenle atlayarak `demirbogaz_<scopeId>.jsonl` kayıtlarını okur.
  Future<StoredScopeData> readSnapshotAndOps(String scopeId) async {
    WorldState? snapshot;
    final snapFile = await _snapshotFile(scopeId);
    if (await snapFile.exists()) {
      try {
        final rawSnap = await snapFile.readAsString();
        final decoded = jsonDecode(rawSnap);
        if (decoded is Map<String, dynamic>) {
          snapshot = WorldState.fromSnapshotJson(decoded);
        }
      } catch (_) {
        snapshot = null;
      }
    }

    final ops = <MapOp>[];
    final logFile = await _opsFile(scopeId);
    if (await logFile.exists()) {
      final rawLines = await logFile.readAsLines();
      for (final line in rawLines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is Map) {
            ops.add(MapOp.fromJson(Map<String, dynamic>.from(decoded)));
          }
        } catch (_) {
          // Ani kapanmada yarım kalmış son satır güvenle atlanır.
        }
      }
    }

    return StoredScopeData(snapshot: snapshot, ops: ops);
  }

  /// Normal işlemler (**Undo dahil!**) asla satır silmez; daima
  /// `FileMode.append + flush()` ile dosya sonuna eklenir.
  Future<void> appendOp(String scopeId, MapOp op) async {
    final file = await _opsFile(scopeId);
    final line = '${jsonEncode(op.toJson())}\n';
    await file.writeAsString(
      line,
      mode: FileMode.append,
      flush: true,
    );
  }

  /// Yalnızca sıkıştırma sırasında `temp + atomic rename` kullanarak temiz
  /// `snapshot_<scopeId>.json` yazar ve eski JSONL günlüğünü sıfırlar.
  Future<void> compactOps(String scopeId, WorldState worldState) async {
    final snapFile = await _snapshotFile(scopeId);
    final snapTmp = File('${snapFile.path}.tmp');
    await snapTmp.writeAsString(
      jsonEncode(worldState.toSnapshotJson()),
      mode: FileMode.write,
      flush: true,
    );
    await snapTmp.rename(snapFile.path);

    final logFile = await _opsFile(scopeId);
    if (await logFile.exists()) {
      final logTmp = File('${logFile.path}.tmp');
      await logTmp.writeAsString('', mode: FileMode.write, flush: true);
      await logTmp.rename(logFile.path);
    }
  }

  /// Aktif kampanyanın `snapshot + opsLog` yedeğini tek JSON metni olarak üretir.
  Future<String> exportBackupJson(
    String scopeId, {
    WorldState? currentWorldState,
  }) async {
    final stored = await readSnapshotAndOps(scopeId);
    final payload = {
      'backupVersion': 1,
      'scopeId': _sanitizeId(scopeId),
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'snapshot': (currentWorldState ?? stored.snapshot)?.toSnapshotJson(),
      'ops': stored.ops.map((o) => o.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// JSON yedek dosyasını verilen [scopeId] kapsamına atomik olarak yükler.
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

    if (snapshot != null) {
      final snapFile = await _snapshotFile(scopeId);
      final snapTmp = File('${snapFile.path}.tmp');
      await snapTmp.writeAsString(
        jsonEncode(snapshot.toSnapshotJson()),
        mode: FileMode.write,
        flush: true,
      );
      await snapTmp.rename(snapFile.path);
    }

    for (final op in ops) {
      await appendOp(scopeId, op);
    }

    return StoredScopeData(snapshot: snapshot, ops: ops);
  }

  /// Belirtilen kapsamın snapshot ve JSONL dosyalarını siler (fabrika sıfırlama).
  Future<void> wipeScope(String scopeId) async {
    final snapFile = await _snapshotFile(scopeId);
    if (await snapFile.exists()) {
      await snapFile.delete();
    }
    final logFile = await _opsFile(scopeId);
    if (await logFile.exists()) {
      await logFile.delete();
    }
  }

  /// Kayıtlı kampanya kimliklerini listeler.
  Future<List<String>> listCampaignIds() async {
    final dir = await _resolveDir();
    final ids = <String>{'default'};
    final entities = dir.listSync();
    final pattern = RegExp(r'^(?:demirbogaz|snapshot)_ops_(.+)\.(?:jsonl|json)$');
    for (final entity in entities) {
      final name = entity.uri.pathSegments.last;
      final match = pattern.firstMatch(name);
      if (match != null && match.group(1) != null) {
        ids.add(match.group(1)!);
      }
    }
    final sorted = ids.toList()..sort();
    return sorted;
  }

  /// JSONL dosyasındaki ham satır sayısını döndürür (sıkıştırma eşiği kontrolü).
  Future<int> countOpLines(String scopeId) async {
    final logFile = await _opsFile(scopeId);
    if (!await logFile.exists()) return 0;
    final lines = await logFile.readAsLines();
    return lines.where((l) => l.trim().isNotEmpty).length;
  }

  /// Test ve doğrulama için ham JSONL dosya yolunu döner.
  Future<File> getOpsFileForDebug(String scopeId) => _opsFile(scopeId);
}
