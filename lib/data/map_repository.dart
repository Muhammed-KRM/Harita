import 'package:demirbogaz_app/core/command/op_log_engine.dart';
import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/data/base_db_loader.dart';
import 'package:demirbogaz_app/data/local_storage_service.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';

/// Salt okunur `baseDb` + `opsLog` birleştiricisi (Single Source of Truth).
class MapRepository {
  final BaseDbLoader baseDbLoader;
  final LocalStorageService storageService;

  const MapRepository({
    required this.baseDbLoader,
    required this.storageService,
  });

  /// Verilen [baseData] üzerine aktif kampanya veya oda kapsamındaki kayıtlı
  /// `snapshot + ops` dosyalarını oynatır.
  Future<WorldState> hydrateFromBase(
    BaseMapData baseData, {
    String? campaignId,
    String? roomId,
  }) async {
    final scopeId = roomId != null
        ? LocalStorageService.roomScope(roomId)
        : LocalStorageService.campaignScope(
            campaignId ?? MapConstants.defaultCampaignId,
          );
    final stored = await storageService.readSnapshotAndOps(scopeId);
    final initial = stored.snapshot ?? WorldState.fromBasePois(baseData.pois);
    return OpLogEngine.replay(initial, stored.ops);
  }

  /// İşlemi ilgili kampanya/oda JSONL dosyasına append-only olarak yazar.
  Future<void> persistOp(
    MapOp op, {
    String? campaignId,
    String? roomId,
  }) async {
    final scopeId = roomId != null
        ? LocalStorageService.roomScope(roomId)
        : LocalStorageService.campaignScope(
            campaignId ?? MapConstants.defaultCampaignId,
          );
    await storageService.appendOp(scopeId, op);
  }

  /// İşlem sayısı eşiği aşıldığında otomatik sıkıştırma yapar.
  Future<bool> compactIfNeeded(
    WorldState worldState, {
    String? campaignId,
    String? roomId,
    int threshold = MapConstants.compactThreshold,
  }) async {
    final scopeId = roomId != null
        ? LocalStorageService.roomScope(roomId)
        : LocalStorageService.campaignScope(
            campaignId ?? MapConstants.defaultCampaignId,
          );
    final count = await storageService.countOpLines(scopeId);
    if (count < threshold) return false;
    await storageService.compactOps(scopeId, worldState);
    return true;
  }

  /// Aktif kampanyayı fabrika durumuna sıfırlar (disk kayıtlarını siler).
  Future<WorldState> resetToFactory(
    BaseMapData baseData, {
    String campaignId = MapConstants.defaultCampaignId,
  }) async {
    await storageService.wipeScope(LocalStorageService.campaignScope(campaignId));
    return WorldState.fromBasePois(baseData.pois);
  }

  /// Verilen paftada (`A1`..`E5`) yeni eklenecek pin için sıradaki `tileNum`
  /// numarasını hesaplar.
  int getNextTileNum(WorldState state, String cell) {
    var maxNum = 0;
    for (final poi in state.poisById.values) {
      if (poi.cell == cell && poi.tileNum != null && poi.tileNum! > maxNum) {
        maxNum = poi.tileNum!;
      }
    }
    return maxNum + 1;
  }
}
