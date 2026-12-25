import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:demirbogaz_app/domain/models/world_state.dart';

/// Salt okunur `baseDb` üzerine `MapOp` dizisini deterministik uygulayan motor.
class OpLogEngine {
  OpLogEngine._();

  /// [ops] dizisini sırasıyla [base] durumuna uygular.
  static WorldState replay(
    WorldState base,
    List<MapOp> ops, {
    bool preserveGmFieldsOnUpdate = false,
  }) {
    var current = base;
    for (final op in ops) {
      current = applySingle(
        current,
        op,
        preserveGmFieldsOnUpdate: preserveGmFieldsOnUpdate,
      );
    }
    return current;
  }

  /// Tek bir [op] kaydını [state] üzerine uygular (idempotent: aynı `opId` iki
  /// kez uygulanmaz).
  static WorldState applySingle(
    WorldState state,
    MapOp op, {
    bool preserveGmFieldsOnUpdate = false,
  }) {
    if (state.appliedOpIds.contains(op.opId)) {
      return state;
    }

    var pois = state.poisById;
    var partyToken = state.partyToken;
    var nextLastActor = state.lastActorByTargetId;
    var mutatedPois = false;

    void ensureMutablePois() {
      if (!mutatedPois) {
        pois = Map<String, PoiModel>.from(state.poisById);
        mutatedPois = true;
      }
    }

    switch (op.type) {
      case MapOpType.addPoi:
        if (op.after != null) {
          final poi = PoiModel.fromJson(op.after!);
          ensureMutablePois();
          pois[poi.id] = poi.copyWith(isDeleted: false);
          nextLastActor = Map<String, String>.from(nextLastActor)
            ..[poi.id] = op.actorId;
        }

      case MapOpType.deletePoi:
        final existing = pois[op.targetId];
        if (existing != null) {
          ensureMutablePois();
          pois[op.targetId] = existing.copyWith(isDeleted: true);
          nextLastActor = Map<String, String>.from(nextLastActor)
            ..[op.targetId] = op.actorId;
        }

      case MapOpType.updatePoi:
        final existing = pois[op.targetId];
        final delta = op.patch ?? op.after;
        if (existing != null && delta != null) {
          ensureMutablePois();
          pois[op.targetId] = existing.applyPatch(
            delta,
            preserveGmFields: preserveGmFieldsOnUpdate,
          );
          nextLastActor = Map<String, String>.from(nextLastActor)
            ..[op.targetId] = op.actorId;
        }

      case MapOpType.movePoi:
        final existing = pois[op.targetId];
        final after = op.after;
        if (existing != null && after != null) {
          final nextX = (after['x'] as num).toDouble();
          final nextY = (after['y'] as num).toDouble();
          final nextCell =
              (after['cell'] as String?) ?? CoordConverter.pixelToCell(nextX, nextY);
          ensureMutablePois();
          pois[op.targetId] = existing.copyWith(
            x: nextX,
            y: nextY,
            cell: nextCell,
          );
          nextLastActor = Map<String, String>.from(nextLastActor)
            ..[op.targetId] = op.actorId;
        }

      case MapOpType.toggleLooted:
        final existing = pois[op.targetId];
        if (existing != null) {
          final nextLooted = op.after?['isLooted'] as bool? ?? !existing.isLooted;
          ensureMutablePois();
          pois[op.targetId] = existing.copyWith(isLooted: nextLooted);
          nextLastActor = Map<String, String>.from(nextLastActor)
            ..[op.targetId] = op.actorId;
        }

      case MapOpType.movePartyToken:
        final after = op.after;
        if (after != null) {
          final nextX = (after['x'] as num).toDouble();
          final nextY = (after['y'] as num).toDouble();
          partyToken = PartyTokenModel(
            x: nextX,
            y: nextY,
            label: (after['label'] as String?) ?? partyToken.label,
            cell: (after['cell'] as String?) ??
                CoordConverter.pixelToCell(nextX, nextY),
            updatedAt: op.ts,
          );
          nextLastActor = Map<String, String>.from(nextLastActor)
            ..[MapConstants.partyTokenTargetId] = op.actorId;
        }

      case MapOpType.batchReveal:
        ensureMutablePois();
        nextLastActor = Map<String, String>.from(nextLastActor);

        // 1) Tam POI snapshot listesi varsa doğrudan upsert et (client tarafı).
        final rawPois = op.after?['pois'];
        if (rawPois is List) {
          for (final entry in rawPois) {
            if (entry is Map) {
              final model = PoiModel.fromJson(Map<String, dynamic>.from(entry));
              pois[model.id] = model.copyWith(
                visibility: VisibilityScope.player,
                isDeleted: false,
              );
              nextLastActor[model.id] = op.actorId;
            }
          }
        }

        // 2) ID listesi ve hedef görünürlük varsa (GM/Undo tarafı) güncelle.
        final rawIds = op.after?['ids'];
        final targetVisibility = VisibilityScope.fromName(
          op.after?['visibility'] as String? ?? VisibilityScope.player.name,
        );
        if (rawIds is List) {
          for (final rawId in rawIds) {
            final id = rawId.toString();
            final existing = pois[id];
            if (existing != null) {
              pois[id] = existing.copyWith(visibility: targetVisibility);
              nextLastActor[id] = op.actorId;
            }
          }
        }

        // 3) Undo için önceki görünürlük haritası verildiyse birebir geri yükle.
        final rawPrevious = op.after?['previousVisibilities'];
        if (rawPrevious is Map) {
          rawPrevious.forEach((key, value) {
            final id = key.toString();
            final existing = pois[id];
            if (existing != null) {
              pois[id] = existing.copyWith(
                visibility: VisibilityScope.fromName(value?.toString()),
              );
              nextLastActor[id] = op.actorId;
            }
          });
        }
    }

    final nextSeq = op.seq != null && op.seq! > state.lastSeq
        ? op.seq!
        : state.lastSeq;
    final nextApplied = Set<String>.from(state.appliedOpIds)..add(op.opId);

    return WorldState(
      poisById: pois,
      partyToken: partyToken,
      lastSeq: nextSeq,
      appliedOpIds: nextApplied,
      lastActorByTargetId: nextLastActor,
    );
  }

  /// Verilen [op] kaydının deterministik ters (`Undo`) işlemini üretir.
  static MapOp invert(
    MapOp op, {
    required String newOpId,
    required String actorId,
    int? ts,
  }) {
    final timestamp = ts ?? DateTime.now().millisecondsSinceEpoch;
    switch (op.type) {
      case MapOpType.addPoi:
        return MapOp(
          opId: newOpId,
          ts: timestamp,
          actorId: actorId,
          type: MapOpType.deletePoi,
          targetId: op.targetId,
          visibility: op.visibility,
          before: op.after,
          after: null,
          inverseOf: op.opId,
        );

      case MapOpType.deletePoi:
        return MapOp(
          opId: newOpId,
          ts: timestamp,
          actorId: actorId,
          type: MapOpType.addPoi,
          targetId: op.targetId,
          visibility: op.visibility,
          before: null,
          after: op.before,
          inverseOf: op.opId,
        );

      case MapOpType.updatePoi:
        return MapOp(
          opId: newOpId,
          ts: timestamp,
          actorId: actorId,
          type: MapOpType.updatePoi,
          targetId: op.targetId,
          visibility: op.visibility,
          patch: op.before,
          before: op.patch ?? op.after,
          after: op.before,
          inverseOf: op.opId,
        );

      case MapOpType.movePoi:
        return MapOp(
          opId: newOpId,
          ts: timestamp,
          actorId: actorId,
          type: MapOpType.movePoi,
          targetId: op.targetId,
          visibility: op.visibility,
          before: op.after,
          after: op.before,
          inverseOf: op.opId,
        );

      case MapOpType.toggleLooted:
        return MapOp(
          opId: newOpId,
          ts: timestamp,
          actorId: actorId,
          type: MapOpType.toggleLooted,
          targetId: op.targetId,
          visibility: op.visibility,
          before: op.after,
          after: op.before,
          inverseOf: op.opId,
        );

      case MapOpType.movePartyToken:
        return MapOp(
          opId: newOpId,
          ts: timestamp,
          actorId: actorId,
          type: MapOpType.movePartyToken,
          targetId: op.targetId,
          visibility: op.visibility,
          before: op.after,
          after: op.before,
          inverseOf: op.opId,
        );

      case MapOpType.batchReveal:
        final prevMap = op.before?['previousVisibilities'];
        return MapOp(
          opId: newOpId,
          ts: timestamp,
          actorId: actorId,
          type: MapOpType.batchReveal,
          targetId: op.targetId,
          visibility: op.visibility,
          before: op.after,
          after: {
            if (op.before?['scopeLabel'] != null)
              'scopeLabel': op.before!['scopeLabel'],
            if (prevMap is Map)
              'previousVisibilities': Map<String, dynamic>.from(prevMap)
            else if (op.before?['ids'] is List)
              'ids': List<String>.from(op.before!['ids'] as List),
            'visibility': op.before?['visibility'] ?? VisibilityScope.gmOnly.name,
          },
          inverseOf: op.opId,
        );
    }
  }
}
