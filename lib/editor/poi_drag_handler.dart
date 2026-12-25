import 'package:demirbogaz_app/core/constants/map_constants.dart';
import 'package:demirbogaz_app/core/utils/coord_converter.dart';
import 'package:demirbogaz_app/core/utils/id_generator.dart';
import 'package:demirbogaz_app/domain/enums/map_enums.dart';
import 'package:demirbogaz_app/domain/enums/op_types.dart';
import 'package:demirbogaz_app/domain/models/map_op.dart';
import 'package:demirbogaz_app/domain/models/party_token_model.dart';
import 'package:demirbogaz_app/domain/models/poi_model.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';

/// Uzun basarak sürüklenen POI veya Parti Piyonu için koordinat hesaplayıcı ve
/// `MOVE_POI` / `MOVE_PARTY_TOKEN` işlem üreticisi.
class PoiDragHandler {
  PoiDragHandler._();

  /// Ekran üzerindeki sürükleme farkını (`screenDelta`) harita piksel uzayına
  /// dönüştürür ve `0..mapWidth × 0..mapHeight` içine kıstırır.
  static (double x, double y) applyScreenDelta({
    required MapCamera camera,
    required double originX,
    required double originY,
    required Offset screenDelta,
  }) {
    final originScreen = camera.latLngToScreenOffset(
      CoordConverter.pixelToLatLng(originX, originY),
    );
    final newScreen = originScreen + screenDelta;
    final newLatLng = camera.screenOffsetToLatLng(newScreen);
    final (rawX, rawY) = CoordConverter.latLngToPixel(newLatLng);
    return (
      rawX.clamp(0.0, MapConstants.mapWidth),
      rawY.clamp(0.0, MapConstants.mapHeight),
    );
  }

  /// Düzenleme kilidi veya ortak oda politikası gereği sürükleme izni denetimi.
  static bool canWrite({
    required bool editLocked,
    required bool isClientConnected,
    required EditPolicy editPolicy,
  }) {
    if (editLocked) return false;
    if (isClientConnected && editPolicy == EditPolicy.gmOnly) return false;
    return true;
  }

  /// Bir POI taşıma (`movePoi`) [MapOp] kaydı oluşturur.
  static MapOp? buildMovePoiOp({
    required PoiModel poi,
    required double newX,
    required double newY,
    required String actorId,
    required bool editLocked,
    bool isClientConnected = false,
    EditPolicy editPolicy = EditPolicy.gmOnly,
  }) {
    if (!canWrite(
      editLocked: editLocked,
      isClientConnected: isClientConnected,
      editPolicy: editPolicy,
    )) {
      return null;
    }

    final clampedX = newX.clamp(0.0, MapConstants.mapWidth);
    final clampedY = newY.clamp(0.0, MapConstants.mapHeight);
    final nextCell = CoordConverter.pixelToCell(clampedX, clampedY);

    return MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.movePoi,
      targetId: poi.id,
      visibility: poi.visibility,
      before: {'x': poi.x, 'y': poi.y, 'cell': poi.cell},
      after: {'x': clampedX, 'y': clampedY, 'cell': nextCell},
    );
  }

  /// Parti piyonu (`PartyToken`) taşıma [MapOp] kaydı oluşturur.
  static MapOp? buildMovePartyTokenOp({
    required PartyTokenModel current,
    required double newX,
    required double newY,
    required String actorId,
    required bool editLocked,
    bool isClientConnected = false,
    EditPolicy editPolicy = EditPolicy.gmOnly,
  }) {
    if (!canWrite(
      editLocked: editLocked,
      isClientConnected: isClientConnected,
      editPolicy: editPolicy,
    )) {
      return null;
    }

    final clampedX = newX.clamp(0.0, MapConstants.mapWidth);
    final clampedY = newY.clamp(0.0, MapConstants.mapHeight);
    final nextCell = CoordConverter.pixelToCell(clampedX, clampedY);

    return MapOp(
      opId: IdGenerator.newOpId(),
      ts: DateTime.now().millisecondsSinceEpoch,
      actorId: actorId,
      type: MapOpType.movePartyToken,
      targetId: MapConstants.partyTokenTargetId,
      visibility: VisibilityScope.player,
      before: {
        'x': current.x,
        'y': current.y,
        'cell': current.cell,
        'label': current.label,
      },
      after: {
        'x': clampedX,
        'y': clampedY,
        'cell': nextCell,
        'label': current.label,
      },
    );
  }
}
