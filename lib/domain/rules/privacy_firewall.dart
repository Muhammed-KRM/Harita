import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';

/// Host'tan oyunculara giden snapshot ve delta mesajlarından `gmOnly` verileri
/// ve GM'e özel alanları temizleyen güvenlik duvarı.
class PrivacyFirewall {
  PrivacyFirewall._();

  /// Oyuncu için güvenli `PoiModel` kopyası üretir.
  ///
  /// `gmOnly` kapsamlı bir POI ise `null` döner (oyuncuya hiç gönderilmez).
  static PoiModel? sanitizePoiForPlayer(PoiModel poi) {
    if (poi.visibility == VisibilityScope.gmOnly) {
      return null;
    }
    return poi.copyWith(
      lootHint: null,
      threat: null,
      gmNote: null,
      gmSecret: null,
      gmTag: null,
      gmStatus: null,
      influenceRadius: null,
    );
  }

  /// `WELCOME_FULL_SYNC` için oyuncuların görebileceği tüm aktif POI'lerin
  /// temizlenmiş anlık görüntüsünü (`playerVisibleSnapshot`) oluşturur.
  static List<PoiModel> buildPlayerVisibleSnapshot(WorldState state) {
    final result = <PoiModel>[];
    for (final poi in state.poisById.values) {
      if (poi.isDeleted) continue;
      final clean = sanitizePoiForPlayer(poi);
      if (clean != null) {
        result.add(clean);
      }
    }
    return result;
  }

  /// Ham JSON haritasından istemci tarafından değiştirilemeyecek veya oyuncuya
  /// sızmaması gereken GM korumalı alanları siler.
  static Map<String, dynamic> stripClientProtectedFields(
    Map<String, dynamic> raw,
  ) {
    final copy = Map<String, dynamic>.from(raw);
    copy.removeWhere((key, _) => PoiModel.gmProtectedFields.contains(key));
    return copy;
  }

  /// Oyunculara yayınlanacak bir `MapOp` kaydını süzer.
  ///
  /// `visibility == VisibilityScope.gmOnly` ise `null` döner (tamamen düşürülür).
  static MapOp? sanitizeOpForPlayer(MapOp op) {
    if (op.visibility == VisibilityScope.gmOnly) {
      return null;
    }

    if (op.type == MapOpType.batchReveal) {
      final rawPois = op.after?['pois'];
      final sanitizedList = <Map<String, dynamic>>[];
      if (rawPois is List) {
        for (final entry in rawPois) {
          if (entry is Map) {
            final model = PoiModel.fromJson(Map<String, dynamic>.from(entry));
            final clean = sanitizePoiForPlayer(model);
            if (clean != null) {
              sanitizedList.add(clean.toJson());
            }
          }
        }
      }
      return op.copyWith(
        patch: null,
        before: null,
        after: {
          if (op.after?['scopeLabel'] != null)
            'scopeLabel': op.after!['scopeLabel'],
          'pois': sanitizedList,
        },
      );
    }

    return op.copyWith(
      patch: op.patch != null ? stripClientProtectedFields(op.patch!) : null,
      before:
          op.before != null ? stripClientProtectedFields(op.before!) : null,
      after: op.after != null ? stripClientProtectedFields(op.after!) : null,
    );
  }
}
